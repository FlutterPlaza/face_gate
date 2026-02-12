import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';

import 'api_key_config.dart';

/// Cloud-based age estimation via FaceGate Cloud API.
class FaceGateCloudProvider implements AgeEstimationProvider {
  FaceGateCloudProvider({required this.config});

  final FaceGateApiConfig config;

  @override
  String get name => 'FaceGate Cloud';

  @override
  ProviderCapabilities get capabilities => ProviderCapabilities(
        supportsOnDevice: false,
        supportsLiveness: true,
        supportsBatchProcessing: true,
        supportedPlatforms: TargetPlatform.values.toList(),
        outputType: AgeOutputType.exact,
      );

  @override
  Future<void> initialize() async {
    // TODO: Validate API key
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    // TODO: Call /v1/verify-age
    throw UnimplementedError();
  }

  @override
  Future<LivenessResult?> checkLiveness(FaceImage image) async {
    // TODO: Call /v1/liveness
    throw UnimplementedError();
  }

  @override
  Future<void> dispose() async {}
}
