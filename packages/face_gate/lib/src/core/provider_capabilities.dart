import 'package:flutter/foundation.dart';

/// Describes what an [AgeEstimationProvider] or [IDVerificationProvider] can do.
class ProviderCapabilities {
  const ProviderCapabilities({
    required this.supportsOnDevice,
    required this.supportsLiveness,
    this.supportsBatchProcessing = false,
    required this.supportedPlatforms,
    required this.outputType,
  });

  /// Whether this provider can run without network access.
  final bool supportsOnDevice;

  /// Whether this provider supports anti-spoofing liveness checks.
  final bool supportsLiveness;

  /// Whether this provider can process multiple images in one call.
  final bool supportsBatchProcessing;

  /// Platforms this provider supports.
  final List<TargetPlatform> supportedPlatforms;

  /// The type of age output this provider returns.
  final AgeOutputType outputType;
}

/// How the provider reports age.
enum AgeOutputType {
  /// Returns a specific age (e.g. 22).
  exact,

  /// Returns an age range (e.g. 18-25).
  range,

  /// Returns only whether a threshold is met (e.g. >= 18).
  threshold,
}
