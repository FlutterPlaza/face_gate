import 'package:face_gate/face_gate.dart';

/// Result of a face-only age estimation.
class AgeEstimationResult {
  const AgeEstimationResult({
    this.estimatedAge,
    this.ageRange,
    required this.confidence,
    required this.meetsMinimumAge,
    required this.minimumAgeChecked,
    this.liveness,
    required this.timestamp,
    required this.providerName,
  });

  /// Estimated exact age (e.g. 22). Null if provider only returns ranges.
  final int? estimatedAge;

  /// Estimated age range (e.g. 18-25). Null if provider returns exact age.
  final AgeRange? ageRange;

  /// Confidence score from 0.0 to 1.0.
  final double confidence;

  /// Whether the estimated age meets the minimum age threshold.
  final bool meetsMinimumAge;

  /// The minimum age threshold that was checked.
  final int minimumAgeChecked;

  /// Liveness check result, if performed.
  final LivenessResult? liveness;

  /// When this verification was performed.
  final DateTime timestamp;

  /// Name of the provider that performed the estimation.
  final String providerName;
}

/// An age range with min and max bounds.
class AgeRange {
  const AgeRange({required this.min, required this.max});

  final int min;
  final int max;

  @override
  String toString() => '$min-$max';
}
