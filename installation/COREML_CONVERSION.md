# CoreML Model Conversion Guide

## Overview

The `face_gate_coreml` plugin requires a compiled CoreML model
(`AgeEstimation.mlmodelc`) placed at:

```
packages/face_gate_coreml/darwin/Classes/Models/AgeEstimation.mlmodelc/
```

This document explains how the model is converted from the source TFLite
format and the workarounds required on modern macOS toolchains.

## Source Model

- **File**: `packages/face_gate_tflite/assets/model_age_nonq.tflite`
- **Author**: shubham0204 (Apache 2.0 license)
- **Input**: Float32 `[1, 200, 200, 3]` NHWC (normalized to [-1, 1])
- **Output**: Float32 `[1, 1]` (age / 116)
- **Architecture**: 6x (Conv2D + LeakyReLU + MaxPool2D) + Reshape + 3x (FC + LeakyReLU) + FC
- **Ops**: CONV_2D, MAX_POOL_2D, LEAKY_RELU, RESHAPE, FULLY_CONNECTED (26 total)

## Quick Start

From the repository root:

```bash
./installation/convert_coreml.sh
```

This creates a fresh Python venv, installs dependencies, converts the model,
compiles it with `xcrun coremlcompiler`, and installs the result.

## Why the Original Script Does Not Work

The original `tools/convert_to_coreml.py` used this pipeline:

```
TFLite --[tf2onnx]--> ONNX --[coremltools]--> .mlpackage --[xcrun]--> .mlmodelc
```

This fails for two independent reasons on modern macOS toolchains:

### Problem 1: TensorFlow 2.20 mutex crash (Python 3.12+, macOS)

TensorFlow 2.20 (the latest release) crashes immediately on import with a
`std::system_error: mutex lock failed` exception when running on Python 3.12+
on macOS with Apple Silicon. This is a known upstream bug in TF's C++ runtime
related to the Metal GPU backend initialization. Since `tf2onnx` imports
TensorFlow, the first conversion step hangs/crashes.

### Problem 2: coremltools 9.0 dropped ONNX input support

Starting with coremltools 9.0, the `"onnx"` source format was removed from
`ct.convert()`. The only supported sources are `"tensorflow"`, `"pytorch"`,
and `"milinternal"`. Even if we produced a valid ONNX file, coremltools
refuses to convert it.

## The Working Solution

The new script `tools/tflite_to_coreml_mil.py` bypasses **both** TensorFlow
and ONNX entirely:

```
TFLite --[tflite flatbuffers]--> parsed layers --[MIL builder]--> .mlpackage --[xcrun]--> .mlmodelc
```

### How it works

1. **Parse TFLite directly** using the `tflite` Python package (a pure-Python
   FlatBuffers reader). This extracts the model graph, operator options, and
   weight tensors without needing TensorFlow at all.

2. **Build CoreML via MIL builder** using `coremltools.converters.mil.mil.Builder`.
   MIL (Model Intermediate Language) is coremltools' internal graph IR. The
   script maps each TFLite operator to its MIL equivalent:

   | TFLite Op           | MIL Op        | Notes                              |
   |---------------------|---------------|------------------------------------|
   | `CONV_2D`           | `mb.conv`     | Weights transposed NHWC -> NCHW    |
   | `MAX_POOL_2D`       | `mb.max_pool` |                                    |
   | `LEAKY_RELU`        | `mb.leaky_relu` | Alpha extracted from options     |
   | `RESHAPE`           | `mb.reshape`  | Flattens for FC transition         |
   | `FULLY_CONNECTED`   | `mb.linear`   | Weights used as-is (already [O,I]) |
   | Fused RELU/RELU6    | `mb.relu` / `mb.clip` | Handled inline             |

3. **Convert MIL program to MLModel** using `ct.convert()` with
   `minimum_deployment_target=ct.target.iOS15`.

4. **Compile** the resulting `.mlpackage` to `.mlmodelc` using
   `xcrun coremlcompiler compile`.

### Key requirement: TensorFlow must NOT be installed

The Python environment used for conversion must **not** have TensorFlow
installed. Coremltools 9.0 auto-imports TF if present, which triggers the
mutex crash. The install script creates a clean venv with only:

- `coremltools>=9`
- `tflite` (FlatBuffers reader)
- `numpy`

## Changes in `tools/`

### Files Added

| File | Purpose |
|------|---------|
| `tools/tflite_to_coreml_mil.py` | **Primary converter** -- TFLite -> CoreML via MIL builder. No TF/ONNX needed. |
| `tools/tflite_to_onnx_custom.py` | Auxiliary TFLite -> ONNX converter using only `tflite` + `onnx` packages. Not used in the main pipeline but useful for debugging or if ONNX support returns to coremltools. |

### Files Unchanged

| File | Status |
|------|--------|
| `tools/convert_to_coreml.py` | **Original script (broken)**. Kept for reference. Uses TF + tf2onnx + coremltools ONNX source, which no longer works. |

### `tools/.venv/`

The existing venv at `tools/.venv/` has TensorFlow installed (which crashes).
The install script creates a **separate** clean venv to avoid conflicts.

## Prerequisites

- macOS with Xcode Command Line Tools (provides `xcrun coremlcompiler`)
- Python 3.10+ (tested with 3.13)
- The source TFLite model at `packages/face_gate_tflite/assets/model_age_nonq.tflite`

## Manual Steps (if not using the install script)

```bash
# 1. Create a clean venv (NO tensorflow)
python3 -m venv /tmp/coreml_venv
/tmp/coreml_venv/bin/pip install coremltools tflite numpy

# 2. Convert TFLite -> CoreML .mlpackage
/tmp/coreml_venv/bin/python tools/tflite_to_coreml_mil.py

# 3. Compile .mlpackage -> .mlmodelc
xcrun coremlcompiler compile AgeEstimation.mlpackage .

# 4. Install compiled model
mkdir -p packages/face_gate_coreml/darwin/Classes/Models
mv AgeEstimation.mlmodelc packages/face_gate_coreml/darwin/Classes/Models/

# 5. Clean up
rm -rf AgeEstimation.mlpackage
```

## Verifying the Output

```bash
ls packages/face_gate_coreml/darwin/Classes/Models/AgeEstimation.mlmodelc/
# Expected: analytics/  coremldata.bin  metadata.json  model.mil  weights/
```

The Swift plugin (`FaceGateCoremlPlugin.swift`) loads the model from
`Bundle(for:).url(forResource: "AgeEstimation", withExtension: "mlmodelc",
subdirectory: "Models")` and uses Vision framework's `VNCoreMLRequest` for
inference.
