import 'dart:io';

import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// On-device age estimation using TensorFlow Lite.
///
/// Uses the shubham0204 age estimation model (200x200 input, exact-age output).
class TFLiteAgeProvider implements AgeEstimationProvider {
  TFLiteAgeProvider({this.modelPath});

  /// Optional custom model path. If null, loads the bundled asset.
  final String? modelPath;

  Interpreter? _interpreter;
  bool _initialized = false;

  static const _defaultAssetPath =
      'packages/face_gate_tflite/assets/model_age_nonq.tflite';

  /// Age scale factor for the model output.
  static const _ageScale = 116.0;

  /// Hardcoded confidence (model has no confidence output).
  static const _defaultConfidence = 0.85;

  @override
  String get name => 'TFLite';

  @override
  ProviderCapabilities get capabilities => const ProviderCapabilities(
        supportsOnDevice: true,
        supportsLiveness: false,
        supportedPlatforms: [TargetPlatform.android, TargetPlatform.linux],
        outputType: AgeOutputType.exact,
      );

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      if (modelPath != null) {
        _interpreter = Interpreter.fromFile(File(modelPath!));
      } else {
        _interpreter = await Interpreter.fromAsset(_defaultAssetPath);
      }
      _initialized = true;
    } catch (e) {
      throw ProviderInitError('Failed to load TFLite model: $e');
    }
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    if (!_initialized || _interpreter == null) {
      throw const ProviderInitError('TFLiteAgeProvider not initialized');
    }

    final Float32List input;
    if (image.bytes != null) {
      input = ImageUtils.preprocessFaceImage(image.bytes!);
    } else if (image.filePath != null) {
      throw ArgumentError(
        'TFLiteAgeProvider requires FaceImage.fromBytes. '
        'Read the file first and pass bytes.',
      );
    } else {
      throw ArgumentError('FaceImage has neither bytes nor filePath');
    }

    // Reshape input to [1, 200, 200, 3]
    final inputTensor = input.reshape([1, 200, 200, 3]);
    final output = List.filled(1, List.filled(1, 0.0));

    _interpreter!.run(inputTensor, output);

    final rawAge = output[0][0] * _ageScale;
    final estimatedAge = rawAge.round().clamp(0, 120);

    return AgeEstimationResult(
      estimatedAge: estimatedAge,
      confidence: _defaultConfidence,
      meetsMinimumAge: false, // Caller sets this based on their threshold
      minimumAgeChecked: 0, // Caller sets this
      timestamp: DateTime.now(),
      providerName: name,
    );
  }

  @override
  Future<LivenessResult?> checkLiveness(FaceImage image) async => null;

  @override
  Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
    _initialized = false;
  }
}
