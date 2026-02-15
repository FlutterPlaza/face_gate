import 'package:face_gate/face_gate.dart';
import 'package:flutter/services.dart';

/// On-device age estimation using Apple CoreML.
///
/// Communicates with native Swift code via a [MethodChannel].
class CoreMLAgeProvider implements AgeEstimationProvider {
  static const _channel = MethodChannel('face_gate_coreml');

  bool _initialized = false;

  /// Hardcoded confidence (model has no confidence output).
  static const _defaultConfidence = 0.85;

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
    if (_initialized) return;

    try {
      await _channel.invokeMethod<void>('initialize');
      _initialized = true;
    } on PlatformException catch (e) {
      throw ProviderInitError('Failed to initialize CoreML: ${e.message}');
    }
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    if (!_initialized) {
      throw const ProviderInitError('CoreMLAgeProvider not initialized');
    }

    if (image.bytes == null) {
      throw ArgumentError(
        'CoreMLAgeProvider requires FaceImage.fromBytes. '
        'Read the file first and pass bytes.',
      );
    }

    try {
      final result = await _channel.invokeMethod<double>(
        'estimateAge',
        {'imageBytes': image.bytes},
      );

      if (result == null) {
        throw const ProviderInitError('CoreML returned null result');
      }

      final estimatedAge = result.round().clamp(0, 120);

      return AgeEstimationResult(
        estimatedAge: estimatedAge,
        confidence: _defaultConfidence,
        meetsMinimumAge: false, // Caller sets this based on their threshold
        minimumAgeChecked: 0, // Caller sets this
        timestamp: DateTime.now(),
        providerName: name,
      );
    } on PlatformException catch (e) {
      throw ProviderInitError('CoreML inference failed: ${e.message}');
    }
  }

  @override
  Future<LivenessResult?> checkLiveness(FaceImage image) async => null;

  @override
  Future<void> dispose() async {
    if (!_initialized) return;

    try {
      await _channel.invokeMethod<void>('dispose');
    } on PlatformException {
      // Best-effort cleanup
    }
    _initialized = false;
  }
}
