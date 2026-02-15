#!/usr/bin/env python3
"""Custom TFLite-to-ONNX converter for age estimation model.

Supports: CONV_2D, MAX_POOL_2D, LEAKY_RELU, RESHAPE, FULLY_CONNECTED.
Does NOT require TensorFlow.
"""

import sys
from pathlib import Path

import numpy as np
import onnx
from onnx import TensorProto, helper, numpy_helper
import tflite
from tflite.BuiltinOperator import BuiltinOperator
from tflite.TensorType import TensorType
from tflite.Padding import Padding
from tflite.ActivationFunctionType import ActivationFunctionType

TFLITE_PATH = Path("packages/face_gate_tflite/assets/model_age_nonq.tflite")
ONNX_PATH = Path("age_estimation.onnx")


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
    return np.frombuffer(data, dtype=dtype).reshape(shape)


def get_tensor_shape(subgraph, tensor_idx):
    tensor = subgraph.Tensors(tensor_idx)
    return [tensor.Shape(i) for i in range(tensor.ShapeLength())]


def get_tensor_name(subgraph, tensor_idx):
    tensor = subgraph.Tensors(tensor_idx)
    name = tensor.Name()
    if name:
        return name.decode().replace("/", "_").replace(":", "_")
    return f"tensor_{tensor_idx}"


def convert():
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

    # Collect ONNX nodes, initializers, intermediate value_infos
    nodes = []
    initializers = []
    value_infos = []
    seen_names = set()

    def unique_name(base):
        name = base
        counter = 0
        while name in seen_names:
            counter += 1
            name = f"{base}_{counter}"
        seen_names.add(name)
        return name

    # Input
    inp_idx = subgraph.Inputs(0)
    inp_shape = get_tensor_shape(subgraph, inp_idx)
    inp_name = get_tensor_name(subgraph, inp_idx)
    # TFLite uses NHWC, ONNX Conv2D uses NCHW — we'll transpose
    onnx_inp_name = "input"

    # We need to transpose input from NHWC to NCHW
    transpose_out = "input_nchw"
    nodes.append(
        helper.make_node("Transpose", [onnx_inp_name], [transpose_out],
                         name="transpose_input", perm=[0, 3, 1, 2])
    )

    # Map TFLite tensor index → ONNX tensor name
    tensor_name_map = {inp_idx: transpose_out}

    # Output
    out_idx = subgraph.Outputs(0)
    out_name = "output"

    def add_activation(act_type, input_name, output_name):
        """Add activation function node if needed."""
        if act_type == ActivationFunctionType.NONE:
            return input_name
        elif act_type == ActivationFunctionType.RELU:
            nodes.append(helper.make_node("Relu", [input_name], [output_name],
                                          name=unique_name("relu")))
            return output_name
        elif act_type == ActivationFunctionType.RELU6:
            nodes.append(helper.make_node("Clip", [input_name], [output_name],
                                          name=unique_name("relu6"),
                                          min=0.0, max=6.0))
            return output_name
        else:
            print(f"Warning: unsupported activation {act_type}, skipping")
            return input_name

    for i in range(subgraph.OperatorsLength()):
        op = subgraph.Operators(i)
        opcode = opcode_map[op.OpcodeIndex()]

        # Get input/output tensor indices
        inp_indices = [op.Inputs(j) for j in range(op.InputsLength())]
        out_indices = [op.Outputs(j) for j in range(op.OutputsLength())]

        # Resolve input names
        def resolve_input(idx):
            if idx in tensor_name_map:
                return tensor_name_map[idx]
            # Must be a constant/weight tensor
            data = get_tensor_data(model, subgraph, idx)
            if data is not None:
                name = unique_name(get_tensor_name(subgraph, idx))
                initializers.append(numpy_helper.from_array(data, name=name))
                tensor_name_map[idx] = name
                return name
            name = unique_name(get_tensor_name(subgraph, idx))
            tensor_name_map[idx] = name
            return name

        def assign_output(idx, name=None):
            if idx == out_idx:
                n = out_name
            elif name:
                n = name
            else:
                n = unique_name(get_tensor_name(subgraph, idx))
            tensor_name_map[idx] = n
            return n

        if opcode == BuiltinOperator.CONV_2D:
            from tflite.Conv2DOptions import Conv2DOptions
            opt_buf = op.BuiltinOptions()
            opts = Conv2DOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)

            stride_h = opts.StrideH()
            stride_w = opts.StrideW()
            dilation_h = opts.DilationHFactor()
            dilation_w = opts.DilationWFactor()
            padding = opts.Padding()
            fused_act = opts.FusedActivationFunction()

            x_name = resolve_input(inp_indices[0])
            # TFLite Conv2D weights: [out_c, kH, kW, in_c] → ONNX: [out_c, in_c, kH, kW]
            w_data = get_tensor_data(model, subgraph, inp_indices[1])
            w_data_transposed = np.transpose(w_data, (0, 3, 1, 2))
            w_name = unique_name("conv_weight")
            initializers.append(numpy_helper.from_array(
                w_data_transposed.astype(np.float32), w_name))

            inputs = [x_name, w_name]
            if len(inp_indices) > 2 and inp_indices[2] != -1:
                b_name = resolve_input(inp_indices[2])
                inputs.append(b_name)

            conv_out = unique_name("conv_out")
            o_name = assign_output(out_indices[0], conv_out if fused_act != ActivationFunctionType.NONE else None)

            # Calculate pads for SAME padding
            attrs = {
                "strides": [stride_h, stride_w],
                "dilations": [dilation_h, dilation_w],
                "kernel_shape": list(w_data_transposed.shape[2:]),
                "group": 1,
            }
            if padding == Padding.SAME:
                attrs["auto_pad"] = "SAME_UPPER"
            else:
                attrs["pads"] = [0, 0, 0, 0]

            if fused_act != ActivationFunctionType.NONE:
                nodes.append(helper.make_node("Conv", inputs, [conv_out],
                                              name=unique_name("conv"), **attrs))
                act_out = assign_output(out_indices[0])
                add_activation(fused_act, conv_out, act_out)
            else:
                nodes.append(helper.make_node("Conv", inputs, [o_name],
                                              name=unique_name("conv"), **attrs))

        elif opcode == BuiltinOperator.MAX_POOL_2D:
            from tflite.Pool2DOptions import Pool2DOptions
            opt_buf = op.BuiltinOptions()
            opts = Pool2DOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)

            stride_h = opts.StrideH()
            stride_w = opts.StrideW()
            filter_h = opts.FilterHeight()
            filter_w = opts.FilterWidth()
            padding = opts.Padding()
            fused_act = opts.FusedActivationFunction()

            x_name = resolve_input(inp_indices[0])
            pool_out = unique_name("pool_out")
            o_name = assign_output(out_indices[0], pool_out if fused_act != ActivationFunctionType.NONE else None)

            attrs = {
                "strides": [stride_h, stride_w],
                "kernel_shape": [filter_h, filter_w],
            }
            if padding == Padding.SAME:
                attrs["auto_pad"] = "SAME_UPPER"
            else:
                attrs["pads"] = [0, 0, 0, 0]

            if fused_act != ActivationFunctionType.NONE:
                nodes.append(helper.make_node("MaxPool", [x_name], [pool_out],
                                              name=unique_name("maxpool"), **attrs))
                act_out = assign_output(out_indices[0])
                add_activation(fused_act, pool_out, act_out)
            else:
                nodes.append(helper.make_node("MaxPool", [x_name], [o_name],
                                              name=unique_name("maxpool"), **attrs))

        elif opcode == BuiltinOperator.LEAKY_RELU:
            from tflite.LeakyReluOptions import LeakyReluOptions
            opt_buf = op.BuiltinOptions()
            opts = LeakyReluOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)
            alpha = opts.Alpha()

            x_name = resolve_input(inp_indices[0])
            o_name = assign_output(out_indices[0])
            nodes.append(helper.make_node("LeakyRelu", [x_name], [o_name],
                                          name=unique_name("leaky_relu"),
                                          alpha=alpha))

        elif opcode == BuiltinOperator.RESHAPE:
            x_name = resolve_input(inp_indices[0])
            # Get target shape from the second input or options
            target_shape = get_tensor_shape(subgraph, out_indices[0])

            # For NCHW→FC transition, we just flatten
            shape_name = unique_name("reshape_shape")
            shape_data = np.array(target_shape, dtype=np.int64)
            initializers.append(numpy_helper.from_array(shape_data, shape_name))

            o_name = assign_output(out_indices[0])
            nodes.append(helper.make_node("Reshape", [x_name, shape_name],
                                          [o_name],
                                          name=unique_name("reshape")))

        elif opcode == BuiltinOperator.FULLY_CONNECTED:
            from tflite.FullyConnectedOptions import FullyConnectedOptions
            opt_buf = op.BuiltinOptions()
            opts = FullyConnectedOptions()
            opts.Init(opt_buf.Bytes, opt_buf.Pos)
            fused_act = opts.FusedActivationFunction()

            x_name = resolve_input(inp_indices[0])

            # FC weights: [out, in] — same as ONNX Gemm/MatMul B
            w_data = get_tensor_data(model, subgraph, inp_indices[1])
            w_name = unique_name("fc_weight")
            initializers.append(numpy_helper.from_array(
                w_data.astype(np.float32), w_name))

            inputs = [x_name, w_name]
            if len(inp_indices) > 2 and inp_indices[2] != -1:
                b_name = resolve_input(inp_indices[2])
                inputs.append(b_name)

            gemm_out = unique_name("fc_out")
            o_name = assign_output(out_indices[0], gemm_out if fused_act != ActivationFunctionType.NONE else None)

            if fused_act != ActivationFunctionType.NONE:
                nodes.append(helper.make_node("Gemm", inputs, [gemm_out],
                                              name=unique_name("gemm"),
                                              transB=1))
                act_out = assign_output(out_indices[0])
                add_activation(fused_act, gemm_out, act_out)
            else:
                nodes.append(helper.make_node("Gemm", inputs, [o_name],
                                              name=unique_name("gemm"),
                                              transB=1))
        else:
            print(f"Warning: unsupported opcode {opcode} at operator {i}")

    # Build ONNX graph
    # Input: NHWC as in TFLite
    graph_input = helper.make_tensor_value_info(
        onnx_inp_name, TensorProto.FLOAT, inp_shape)

    # Output
    out_shape = get_tensor_shape(subgraph, out_idx)
    graph_output = helper.make_tensor_value_info(
        out_name, TensorProto.FLOAT, out_shape)

    graph = helper.make_graph(
        nodes,
        "age_estimation",
        [graph_input],
        [graph_output],
        initializer=initializers,
    )

    onnx_model = helper.make_model(graph, opset_imports=[helper.make_opsetid("", 17)])
    onnx_model.ir_version = 8

    # Validate
    onnx.checker.check_model(onnx_model)
    print("ONNX model validation passed!")

    onnx.save(onnx_model, str(ONNX_PATH))
    print(f"Saved ONNX model to {ONNX_PATH}")


if __name__ == "__main__":
    convert()
