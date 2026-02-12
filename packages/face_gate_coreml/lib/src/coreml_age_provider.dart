import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';

/// On-device age estimation using Apple CoreML.
class CoreMLAgeProvider implements AgeEstimationProvider {
  @override
  String get name => 'CoreML';

  @override
  ProviderCapabilities get capabilities => const ProviderCapabilities(
        supportsOnDevice: true,
        supportsLiveness: false,
        supportedPlatforms: [TargetPlatform.iOS, TargetPlatform.macOS],
        outputType: AgeOutputType.exact,
      );

  @override
  Future<void> initialize() async {
    // TODO: Load CoreML model via platform channel
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    // TODO: Run inference via platform channel
    throw UnimplementedError();
  }

  @override
  Future<void> dispose() async {}
}
