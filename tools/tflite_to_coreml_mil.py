#!/usr/bin/env python3
"""Convert TFLite age estimation model → CoreML using MIL builder.

No TensorFlow or ONNX required. Reads TFLite flatbuffers directly and
constructs the CoreML model using coremltools' MIL (Model Intermediate
Language) builder.

Usage:
    /tmp/coreml_venv/bin/python tools/tflite_to_coreml_mil.py
"""

import shutil
from pathlib import Path

import numpy as np
import tflite
from tflite.BuiltinOperator import BuiltinOperator
from tflite.TensorType import TensorType
from tflite.Padding import Padding
from tflite.ActivationFunctionType import ActivationFunctionType

import coremltools as ct
from coremltools.converters.mil.mil import Builder as mb

TFLITE_PATH = Path("packages/face_gate_tflite/assets/model_age_nonq.tflite")
COREML_OUTPUT = Path("AgeEstimation.mlpackage")


def get_tensor_data(model, subgraph, tensor_idx):
    """Extract numpy array from a TFLite tensor."""
    tensor = subgraph.Tensors(tensor_idx)
    buf_idx = tensor.Buffer()
    buf = model.Buffers(buf_idx)
    if buf.DataLength() == 0:
        return None
    data = buf.DataAsNumpy()
    dtype_map = {
        TensorType.FLOAT32: np.float32,
        TensorType.INT32: np.int32,
        TensorType.INT64: np.int64,
    }
    dtype = dtype_map.get(tensor.Type(), np.float32)
    shape = [tensor.Shape(i) for i in range(tensor.ShapeLength())]
    return np.frombuffer(data, dtype=dtype).reshape(shape).copy()


def get_tensor_shape(subgraph, tensor_idx):
    tensor = subgraph.Tensors(tensor_idx)
    return [tensor.Shape(i) for i in range(tensor.ShapeLength())]


def parse_tflite():
    """Parse TFLite model and return a list of layer descriptors."""
    with open(TFLITE_PATH, "rb") as f:
        buf = f.read()

    model = tflite.Model.GetRootAs(buf)
    subgraph = model.Subgraphs(0)

    # Build opcode map
    opcode_map = {}
    for i in range(model.OperatorCodesLength()):
        code = model.OperatorCodes(i)
        builtin = code.BuiltinCode()
        if builtin == 0:
            builtin = code.DeprecatedBuiltinCode()
        opcode_map[i] = builtin

    layers = []

    for i in range(subgraph.OperatorsLength()):
        op = subgraph.Operators(i)
        opcode = opcode_map[op.OpcodeIndex()]
        inp_indices = [op.Inputs(j) for j in range(op.InputsLength())]
        out_indices = [op.Outputs(j) for j in range(op.OutputsLength())]

        layer = {"opcode": opcode, "index": i}

        if opcode == BuiltinOperator.CONV_2D:
            from tflite.Conv2DOptions import Conv2DOptions
            opt_buf = op.BuiltinOptions()
            opts = Conv2DOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)

            # TFLite weights: [out_c, kH, kW, in_c] → CoreML (NCHW): [out_c, in_c, kH, kW]
            w_data = get_tensor_data(model, subgraph, inp_indices[1])
            w_nchw = np.transpose(w_data, (0, 3, 1, 2)).astype(np.float32)

            b_data = None
            if len(inp_indices) > 2 and inp_indices[2] != -1:
                b_data = get_tensor_data(model, subgraph, inp_indices[2]).astype(np.float32)

            layer.update({
                "type": "conv",
                "weight": w_nchw,
                "bias": b_data,
                "strides": [opts.StrideH(), opts.StrideW()],
                "dilations": [opts.DilationHFactor(), opts.DilationWFactor()],
                "pad_type": "same" if opts.Padding() == Padding.SAME else "valid",
                "fused_act": opts.FusedActivationFunction(),
            })

        elif opcode == BuiltinOperator.MAX_POOL_2D:
            from tflite.Pool2DOptions import Pool2DOptions
            opt_buf = op.BuiltinOptions()
            opts = Pool2DOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)

            layer.update({
                "type": "max_pool",
                "kernel_sizes": [opts.FilterHeight(), opts.FilterWidth()],
                "strides": [opts.StrideH(), opts.StrideW()],
                "pad_type": "same" if opts.Padding() == Padding.SAME else "valid",
                "fused_act": opts.FusedActivationFunction(),
            })

        elif opcode == BuiltinOperator.LEAKY_RELU:
            from tflite.LeakyReluOptions import LeakyReluOptions
            opt_buf = op.BuiltinOptions()
            opts = LeakyReluOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)

            layer.update({
                "type": "leaky_relu",
                "alpha": opts.Alpha(),
            })

        elif opcode == BuiltinOperator.RESHAPE:
            target_shape = get_tensor_shape(subgraph, out_indices[0])
            layer.update({
                "type": "reshape",
                "target_shape": target_shape,
            })

        elif opcode == BuiltinOperator.FULLY_CONNECTED:
            from tflite.FullyConnectedOptions import FullyConnectedOptions
            opt_buf = op.BuiltinOptions()
            opts = FullyConnectedOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)

            w_data = get_tensor_data(model, subgraph, inp_indices[1]).astype(np.float32)
            b_data = None
            if len(inp_indices) > 2 and inp_indices[2] != -1:
                b_data = get_tensor_data(model, subgraph, inp_indices[2]).astype(np.float32)

            layer.update({
                "type": "fully_connected",
                "weight": w_data,
                "bias": b_data,
                "fused_act": opts.FusedActivationFunction(),
            })
        else:
            print(f"Warning: unsupported opcode {opcode}")
            continue

        layers.append(layer)

    return layers


def apply_fused_activation(x, act_type, name_prefix):
    """Apply fused activation if present."""
    if act_type == ActivationFunctionType.NONE:
        return x
    elif act_type == ActivationFunctionType.RELU:
        return mb.relu(x=x, name=f"{name_prefix}_relu")
    elif act_type == ActivationFunctionType.RELU6:
        return mb.clip(x=x, alpha=0.0, beta=6.0, name=f"{name_prefix}_relu6")
    else:
        print(f"Warning: unsupported fused activation {act_type}")
        return x


def build_coreml_model(layers):
    """Build CoreML model using MIL builder."""

    # Input: NHWC [1, 200, 200, 3] — we transpose to NCHW [1, 3, 200, 200]
    @mb.program(
        input_specs=[mb.TensorSpec(shape=(1, 3, 200, 200))],
        opset_version=ct.target.iOS15,
    )
    def prog(x):
        # x is already in NCHW [1, 3, 200, 200]
        for i, layer in enumerate(layers):
            ltype = layer["type"]
            name = f"{ltype}_{i}"

            if ltype == "conv":
                x = mb.conv(
                    x=x,
                    weight=layer["weight"],
                    bias=layer["bias"],
                    strides=layer["strides"],
                    dilations=layer["dilations"],
                    pad_type=layer["pad_type"],
                    name=name,
                )
                x = apply_fused_activation(x, layer["fused_act"], name)

            elif ltype == "max_pool":
                x = mb.max_pool(
                    x=x,
                    kernel_sizes=layer["kernel_sizes"],
                    strides=layer["strides"],
                    pad_type=layer["pad_type"],
                    name=name,
                )
                x = apply_fused_activation(x, layer["fused_act"], name)

            elif ltype == "leaky_relu":
                x = mb.leaky_relu(x=x, alpha=layer["alpha"], name=name)

            elif ltype == "reshape":
                # Flatten for FC layer: [1, C, H, W] → [1, C*H*W]
                x = mb.reshape(x=x, shape=np.array(layer["target_shape"], dtype=np.int32), name=name)

            elif ltype == "fully_connected":
                x = mb.linear(
                    x=x,
                    weight=layer["weight"],
                    bias=layer["bias"],
                    name=name,
                )
                x = apply_fused_activation(x, layer["fused_act"], name)

        return x

    return prog


def main():
    if not TFLITE_PATH.exists():
        print(f"Error: {TFLITE_PATH} not found")
        return

    print("Step 1: Parsing TFLite model...")
    layers = parse_tflite()
    print(f"  Found {len(layers)} layers: {[l['type'] for l in layers]}")

    print("Step 2: Building CoreML model via MIL builder...")
    prog = build_coreml_model(layers)

    print("Step 3: Converting MIL program to MLModel...")
    mlmodel = ct.convert(
        prog,
        minimum_deployment_target=ct.target.iOS15,
    )

    # Save
    if COREML_OUTPUT.exists():
        shutil.rmtree(COREML_OUTPUT)
    mlmodel.save(str(COREML_OUTPUT))
    print(f"Step 4: Saved CoreML model to {COREML_OUTPUT}")


if __name__ == "__main__":
    main()
