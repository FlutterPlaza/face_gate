#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
# Convert TFLite age estimation model → compiled CoreML (.mlmodelc)
#
# Usage:  ./installation/convert_coreml.sh
# Run from the repository root.
#
# Prerequisites:
#   - macOS with Xcode Command Line Tools (xcrun coremlcompiler)
#   - Python 3.10+
#
# Output:
#   packages/face_gate_coreml/darwin/Classes/Models/AgeEstimation.mlmodelc/
# ──────────────────────────────────────────────────────────────────────
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

TFLITE_MODEL="packages/face_gate_tflite/assets/model_age_nonq.tflite"
CONVERTER="tools/tflite_to_coreml_mil.py"
MLPACKAGE="AgeEstimation.mlpackage"
MLMODELC="AgeEstimation.mlmodelc"
DEST_DIR="packages/face_gate_coreml/darwin/Classes/Models"
VENV_DIR="/tmp/face_gate_coreml_venv"

# ── Colours ──────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Colour

info()  { printf "${GREEN}[INFO]${NC}  %s\n" "$*"; }
warn()  { printf "${YELLOW}[WARN]${NC}  %s\n" "$*"; }
fail()  { printf "${RED}[FAIL]${NC}  %s\n" "$*"; exit 1; }

# ── Pre-flight checks ───────────────────────────────────────────────
info "Checking prerequisites..."

[ -f "$TFLITE_MODEL" ] || fail "TFLite model not found: $TFLITE_MODEL"
[ -f "$CONVERTER" ]    || fail "Converter script not found: $CONVERTER"

command -v python3 >/dev/null 2>&1 || fail "python3 not found"
command -v xcrun   >/dev/null 2>&1 || fail "xcrun not found (install Xcode CLT)"

xcrun --find coremlcompiler >/dev/null 2>&1 \
    || fail "coremlcompiler not found (install Xcode CLT)"

info "All prerequisites satisfied."

# ── Step 1: Create clean Python venv ─────────────────────────────────
# IMPORTANT: TensorFlow must NOT be installed in this venv.
# coremltools auto-imports TF if present, and TF 2.20 crashes on
# macOS + Python 3.12+ with a C++ mutex bug.
info "Step 1/4: Creating clean Python venv at $VENV_DIR ..."

if [ -d "$VENV_DIR" ]; then
    warn "Removing existing venv at $VENV_DIR"
    rm -rf "$VENV_DIR"
fi

python3 -m venv "$VENV_DIR"
"$VENV_DIR/bin/pip" install --quiet --upgrade pip
"$VENV_DIR/bin/pip" install --quiet coremltools tflite numpy

info "Venv ready. Packages installed:"
"$VENV_DIR/bin/pip" list --format=columns 2>/dev/null \
    | grep -iE "coremltools|tflite|numpy" || true

# ── Step 2: Convert TFLite → CoreML .mlpackage ──────────────────────
info "Step 2/4: Converting TFLite → CoreML .mlpackage ..."

# Clean any leftover from a previous run
[ -d "$MLPACKAGE" ] && rm -rf "$MLPACKAGE"
[ -d "$MLMODELC" ]  && rm -rf "$MLMODELC"

"$VENV_DIR/bin/python" "$CONVERTER"

[ -d "$MLPACKAGE" ] || fail "Conversion failed: $MLPACKAGE not produced"
info "Created $MLPACKAGE"

# ── Step 3: Compile .mlpackage → .mlmodelc ───────────────────────────
info "Step 3/4: Compiling .mlpackage → .mlmodelc with xcrun ..."

xcrun coremlcompiler compile "$MLPACKAGE" .

[ -d "$MLMODELC" ] || fail "Compilation failed: $MLMODELC not produced"
info "Compiled $MLMODELC"

# ── Step 4: Install into plugin bundle ───────────────────────────────
info "Step 4/4: Installing into $DEST_DIR ..."

mkdir -p "$DEST_DIR"

# Remove previous install if present
[ -d "$DEST_DIR/$MLMODELC" ] && rm -rf "$DEST_DIR/$MLMODELC"

mv "$MLMODELC" "$DEST_DIR/"

# Clean up intermediate files
rm -rf "$MLPACKAGE"

info "Installed: $DEST_DIR/$MLMODELC"

# ── Verify ───────────────────────────────────────────────────────────
if [ -d "$DEST_DIR/$MLMODELC" ]; then
    info "Verification passed. Contents:"
    ls -la "$DEST_DIR/$MLMODELC/"
    printf "\n${GREEN}Done!${NC} CoreML model ready at:\n"
    printf "  %s/%s\n" "$DEST_DIR" "$MLMODELC"
else
    fail "Verification failed: $DEST_DIR/$MLMODELC not found"
fi
