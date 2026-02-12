import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';

/// On-device age estimation using TensorFlow Lite.
class TFLiteAgeProvider implements AgeEstimationProvider {
  TFLiteAgeProvider({this.modelPath});

  final String? modelPath;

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
    // TODO: Load TFLite model
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    // TODO: Run inference
    throw UnimplementedError();
  }

  @override
  Future<void> dispose() async {
    // TODO: Release model
  }
}
