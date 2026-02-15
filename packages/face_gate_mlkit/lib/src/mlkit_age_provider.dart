import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';

/// On-device face detection + age estimation using Google ML Kit.
class MLKitAgeProvider implements AgeEstimationProvider {
  @override
  String get name => 'ML Kit';

  @override
  ProviderCapabilities get capabilities => const ProviderCapabilities(
        supportsOnDevice: true,
        supportsLiveness: false,
        supportedPlatforms: [TargetPlatform.android, TargetPlatform.iOS],
        outputType: AgeOutputType.range,
      );

  @override
  Future<void> initialize() async {
    // TODO: Initialize ML Kit face detector
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    // TODO: Run ML Kit face detection + age estimation
    throw UnimplementedError();
  }

  @override
  Future<LivenessResult?> checkLiveness(FaceImage image) async => null;

  @override
  Future<void> dispose() async {}
}
