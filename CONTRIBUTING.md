# Contributing to FaceGate

Thanks for your interest in contributing to FaceGate! This guide covers
everything you need to get the project running, pass CI, and submit a PR.

## Prerequisites

| Tool | Version | Install |
|------|---------|---------|
| Flutter | >= 3.24.0 | [flutter.dev/docs/get-started](https://flutter.dev/docs/get-started/install) |
| Dart | >= 3.5.0 | Bundled with Flutter |
| Melos | latest | `dart pub global activate melos` |
| Python | >= 3.10 | Required only for CoreML model conversion |
| Xcode CLT | latest | Required only for CoreML compilation (macOS) |

## Repository Layout

```
face_gate/
├── packages/
│   ├── face_gate/              # Core: interfaces, widgets, API, utils
│   │   ├── example/            # Demo Flutter app
│   │   └── test/               # Core tests (30+)
│   ├── face_gate_tflite/       # TFLite provider (Android, Linux)
│   │   ├── assets/             # Bundled .tflite models
│   │   └── test/
│   ├── face_gate_coreml/       # CoreML provider (iOS, macOS)
│   │   ├── darwin/Classes/     # Swift plugin + compiled .mlmodelc
│   │   └── test/
│   ├── face_gate_onnx/         # ONNX Runtime provider
│   ├── face_gate_mlkit/        # Google ML Kit provider
│   ├── face_gate_cloud/        # Cloud API provider
│   └── face_gate_id_cloud/     # Cloud ID verification provider
├── tools/                      # Model conversion scripts
├── installation/               # Setup guides and install scripts
├── .github/workflows/          # CI/CD (analyze, test, publish)
└── melos.yaml                  # Monorepo configuration
```

## Getting Started

### 1. Clone and bootstrap

```bash
git clone https://github.com/FlutterPlaza/face_gate.git
cd face_gate

# Install Melos (one-time)
dart pub global activate melos

# Resolve all workspace dependencies
melos bootstrap
```

### 2. Run the tests

```bash
# All tests across every package that has a test/ directory
melos run test
```

Or test a single package:

```bash
cd packages/face_gate && flutter test
cd packages/face_gate_coreml && flutter test
cd packages/face_gate_tflite && flutter test
```

### 3. Lint and format

```bash
melos run analyze   # dart analyze --fatal-infos on every package
melos run format    # dart format --set-exit-if-changed
```

CI runs both of these, so fix any issues before pushing.

### 4. Run the example app

```bash
cd packages/face_gate/example
flutter run
```

The example app auto-selects the right provider for the current platform:

| Platform | Provider | Model |
|----------|----------|-------|
| iOS / macOS | `CoreMLAgeProvider` | `AgeEstimation.mlmodelc` |
| Android / Linux | `TFLiteAgeProvider` | `model_age_nonq.tflite` |

## Building the CoreML Model (macOS contributors only)

The CoreML provider needs a compiled `.mlmodelc` model. If you need to
rebuild it (e.g. after updating the source TFLite model):

```bash
./installation/convert_coreml.sh
```

This script:

1. Creates a **clean** Python venv (no TensorFlow -- see below)
2. Runs `tools/tflite_to_coreml_mil.py` to convert TFLite -> CoreML `.mlpackage`
3. Compiles with `xcrun coremlcompiler compile` -> `.mlmodelc`
4. Places the result in `packages/face_gate_coreml/darwin/Classes/Models/`

See [installation/COREML_CONVERSION.md](installation/COREML_CONVERSION.md)
for the full technical explanation and workarounds.

**Why a special script?** The original `tools/convert_to_coreml.py` used
TensorFlow + tf2onnx + coremltools ONNX source. This no longer works because:

- TF 2.20 crashes on macOS + Python 3.12+ (C++ mutex bug)
- coremltools 9.0 dropped ONNX as an input format

The replacement (`tools/tflite_to_coreml_mil.py`) reads the TFLite
FlatBuffer directly and builds the CoreML model via coremltools' MIL builder,
bypassing both TensorFlow and ONNX entirely.

## What's in `tools/`

| File | Status | Purpose |
|------|--------|---------|
| `tflite_to_coreml_mil.py` | **Working** | TFLite -> CoreML via MIL builder (no TF needed) |
| `tflite_to_onnx_custom.py` | Auxiliary | TFLite -> ONNX using only `tflite` + `onnx` packages |
| `convert_to_coreml.py` | Broken | Original TF-based converter, kept for reference |

## Test Coverage

| Package | Tests | What's covered |
|---------|-------|----------------|
| `face_gate` | ~30 | FaceGateAPI, ImageUtils, AuditLogger, AgeGateWidget, ConsentDialog |
| `face_gate_coreml` | 8 | Provider capabilities, platform channel (mocked), error paths |
| `face_gate_tflite` | 4 | Provider capabilities, init guards, dispose safety |
| `example` | 1 | App renders home page |

Tests use `mocktail` for mocking and run without a physical device (platform
channels are stubbed).

## Architecture Overview

```
AgeGateWidget / FaceGateAPI          (face_gate)
        │
  AgeEstimationProvider (abstract)   (face_gate)
        │
   ┌────┼────────┬──────────┐
 TFLite CoreML  ONNX     Cloud      (provider packages)
```

Each provider package implements `AgeEstimationProvider` and handles its own
model loading, preprocessing, and inference. The core package owns the widget,
consent flow, audit logging, and image utilities.

## Building for Specific Platforms

```bash
cd packages/face_gate/example

# iOS (CoreML model must be built first)
flutter build ios

# Android (TFLite models bundled as assets)
flutter build apk

# macOS (shared Darwin source with iOS)
flutter build macos
```

## Submitting a Pull Request

1. **Fork and branch** -- create a feature branch from `main`.
2. **Bootstrap** -- run `melos bootstrap` after any pubspec changes.
3. **Write tests** -- add tests for new code. All packages use `flutter_test`
   and `mocktail`.
4. **Pass CI locally** before pushing:
   ```bash
   melos run analyze
   melos run format
   melos run test
   ```
5. **Open a PR** against `main`. CI will run analyze, format, and test
   automatically.
6. **Keep PRs focused** -- one feature or fix per PR.

## CI Pipeline

CI runs on every push to `main` and on pull requests
(`.github/workflows/ci.yml`):

| Job | Runs on | Steps |
|-----|---------|-------|
| **analyze** | ubuntu-latest | `melos bootstrap` -> `melos run analyze` -> `melos run format` |
| **test** | ubuntu-latest | `melos bootstrap` -> `melos run test` (depends on analyze passing) |

## Publishing (Maintainers)

Releases are triggered by pushing a tag matching `*-v*`:

```bash
# Example: release face_gate v0.2.0
git tag face_gate-v0.2.0
git push origin face_gate-v0.2.0
```

This triggers `.github/workflows/publish.yml` which runs
`melos publish --no-dry-run --yes`.

To dry-run locally:

```bash
melos publish --dry-run
```

## Source Model

The age estimation model is by
[shubham0204](https://github.com/shubham0204/Age-Gender_Estimation_TF-Android)
(Apache 2.0). Specs:

- **Input**: Float32 `[1, 200, 200, 3]` NHWC, normalized to `[-1, 1]`
- **Output**: Float32 `[1, 1]` -- value is `age / 116`, multiply by 116 to
  get predicted age
- **MAE**: ~2.4 years
- **Architecture**: 6x (Conv2D + LeakyReLU + MaxPool) -> Reshape -> 3x
  (FC + LeakyReLU) -> FC

## Questions?

Open an issue at
[github.com/FlutterPlaza/face_gate/issues](https://github.com/FlutterPlaza/face_gate/issues).
