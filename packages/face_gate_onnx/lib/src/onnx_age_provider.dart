import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';

/// Cross-platform on-device age estimation using ONNX Runtime.
class OnnxAgeProvider implements AgeEstimationProvider {
  OnnxAgeProvider({this.modelPath});

  final String? modelPath;

  @override
  String get name => 'ONNX Runtime';

  @override
  ProviderCapabilities get capabilities => ProviderCapabilities(
        supportsOnDevice: true,
        supportsLiveness: false,
        supportedPlatforms: TargetPlatform.values.toList(),
        outputType: AgeOutputType.exact,
      );

  @override
  Future<void> initialize() async {
    // TODO: Load ONNX model
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    // TODO: Run inference
    throw UnimplementedError();
  }

  @override
  Future<LivenessResult?> checkLiveness(FaceImage image) async => null;

  @override
  Future<void> dispose() async {}
}
