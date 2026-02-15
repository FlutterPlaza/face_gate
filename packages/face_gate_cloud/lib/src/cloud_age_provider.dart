import 'dart:io';

import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';

import 'api_key_config.dart';
import 'facegate_client.dart';

/// Cloud-based age estimation via FaceGate Cloud API.
///
/// Provides high-accuracy age estimation with optional liveness detection,
/// powered by AWS Rekognition on the server side. Works on all platforms.
class FaceGateCloudProvider implements AgeEstimationProvider {
  FaceGateCloudProvider({
    required FaceGateApiConfig config,
    FaceGateClient? client,
  })  : _config = config,
        _client = client ?? FaceGateClient(config: config);

  final FaceGateApiConfig _config;
  final FaceGateClient _client;
  bool _initialized = false;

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
    if (_initialized) return;
    try {
      await _client.validateApiKey();
      _initialized = true;
    } on AgeGateError {
      rethrow;
    } catch (e) {
      throw ProviderInitError('Failed to initialize FaceGate Cloud: $e');
    }
  }

  @override
  Future<AgeEstimationResult> estimateAge(FaceImage image) async {
    if (!_initialized) {
      throw const ProviderInitError('FaceGateCloudProvider not initialized');
    }

    final imageBytes = await _resolveBytes(image);

    final response = await _client.verifyAge(
      imageBytes: imageBytes,
      minimumAge: _config.minimumAge,
    );

    return AgeEstimationResult(
      estimatedAge: response.ageEstimate,
      ageRange: AgeRange(min: response.ageLow, max: response.ageHigh),
      confidence: response.confidence,
      meetsMinimumAge: response.meetsMinimumAge,
      minimumAgeChecked: response.minimumAgeChecked,
      timestamp: response.timestamp,
      providerName: name,
    );
  }

  @override
  Future<LivenessResult?> checkLiveness(FaceImage image) async {
    if (!_initialized) {
      throw const ProviderInitError('FaceGateCloudProvider not initialized');
    }

    final imageBytes = await _resolveBytes(image);

    final response = await _client.verifyAge(
      imageBytes: imageBytes,
      includeLiveness: true,
      minimumAge: _config.minimumAge,
    );

    if (response.liveness == null) return null;

    return LivenessResult(
      isLive: response.liveness!.isLive,
      confidence: response.liveness!.confidence,
      spoofType: response.liveness!.spoofType,
    );
  }

  @override
  Future<void> dispose() async {
    _client.close();
    _initialized = false;
  }

  Future<Uint8List> _resolveBytes(FaceImage image) async {
    if (image.bytes != null) return image.bytes!;
    if (image.filePath != null) return File(image.filePath!).readAsBytes();
    throw ArgumentError('FaceImage has neither bytes nor filePath');
  }
}
