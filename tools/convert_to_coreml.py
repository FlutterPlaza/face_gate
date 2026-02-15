#!/usr/bin/env python3
"""Convert the TFLite age estimation model to CoreML format.

Requirements:
    pip install coremltools tensorflow tf2onnx onnx numpy

Usage:
    source tools/.venv/bin/activate
    python tools/convert_to_coreml.py

Pipeline: TFLite → ONNX → CoreML .mlpackage → compiled .mlmodelc
The compiled model is placed at:
    packages/face_gate_coreml/darwin/Classes/Models/AgeEstimation.mlmodelc/
"""

import shutil
import subprocess
import sys
from pathlib import Path

TFLITE_MODEL = Path("packages/face_gate_tflite/assets/model_age_nonq.tflite")
ONNX_MODEL = Path("age_estimation.onnx")
COREML_OUTPUT = Path("AgeEstimation.mlpackage")
COREML_COMPILED = Path("AgeEstimation.mlmodelc")
DEST_DIR = Path("packages/face_gate_coreml/darwin/Classes/Models")


def tflite_to_onnx():
    """Convert TFLite → ONNX using tf2onnx."""
    print(f"Step 1: Converting {TFLITE_MODEL} → {ONNX_MODEL}")

    result = subprocess.run(
        [
            sys.executable, "-m", "tf2onnx.convert",
            "--tflite", str(TFLITE_MODEL),
            "--output", str(ONNX_MODEL),
        ],
        capture_output=True,
        text=True,
    )

    if result.returncode != 0:
        print(f"tf2onnx conversion failed:\n{result.stderr}")
        sys.exit(1)

    print(f"ONNX model saved: {ONNX_MODEL}")


def onnx_to_coreml():
    """Convert ONNX → CoreML using coremltools."""
    import coremltools as ct

    print(f"Step 2: Converting {ONNX_MODEL} → {COREML_OUTPUT}")

    model = ct.convert(
        str(ONNX_MODEL),
        source="auto",
        minimum_deployment_target=ct.target.iOS15,
    )

    model.save(str(COREML_OUTPUT))
    print(f"CoreML model saved: {COREML_OUTPUT}")


def compile_model():
    """Compile .mlpackage → .mlmodelc using xcrun."""
    print(f"Step 3: Compiling {COREML_OUTPUT} → {COREML_COMPILED}")

    result = subprocess.run(
        ["xcrun", "coremlcompiler", "compile", str(COREML_OUTPUT), "."],
        capture_output=True,
        text=True,
    )

    if result.returncode != 0:
        print(f"Compilation failed:\n{result.stderr}")
        sys.exit(1)

    if not COREML_COMPILED.exists():
        print(f"Error: Expected {COREML_COMPILED} not found after compilation")
        sys.exit(1)

    print(f"Compiled successfully: {COREML_COMPILED}")


def install():
    """Move compiled model to plugin bundle location."""
    dest = DEST_DIR / "AgeEstimation.mlmodelc"
    if dest.exists():
        shutil.rmtree(dest)

    DEST_DIR.mkdir(parents=True, exist_ok=True)
    shutil.move(str(COREML_COMPILED), str(dest))
    print(f"Step 4: Installed model to {dest}")


def cleanup():
    """Remove intermediate files."""
    for path in [ONNX_MODEL, COREML_OUTPUT]:
        if path.is_file():
            path.unlink()
        elif path.is_dir():
            shutil.rmtree(path)
    print("Cleaned up intermediate files.")


def main():
    if not TFLITE_MODEL.exists():
        print(f"Error: TFLite model not found at {TFLITE_MODEL}")
        sys.exit(1)

    tflite_to_onnx()
    onnx_to_coreml()
    compile_model()
    install()
    cleanup()

    print(f"\nDone! CoreML model ready at:\n  {DEST_DIR / 'AgeEstimation.mlmodelc'}")


if __name__ == "__main__":
    main()
