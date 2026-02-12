import 'package:face_gate/face_gate.dart';

/// Combined result for ID + Face verification mode.
class IDVerificationResult extends AgeEstimationResult {
  IDVerificationResult({
    required super.confidence,
    required super.meetsMinimumAge,
    required super.minimumAgeChecked,
    required super.timestamp,
    required super.providerName,
    super.estimatedAge,
    super.ageRange,
    super.liveness,
    required this.document,
    required this.faceMatch,
  });

  /// The document scan result.
  final DocumentScanResult document;

  /// Face match result (selfie vs. document photo).
  final FaceMatchResult faceMatch;

  /// Whether the scanned document is valid and not expired.
  bool get documentValid => document.isValid && !document.isExpired;

  /// Whether the face match passed the threshold.
  bool get faceMatchPassed => faceMatch.isMatch;

  /// Whether all checks passed: age + document + face match + liveness.
  bool get overallPassed =>
      meetsMinimumAge &&
      documentValid &&
      faceMatchPassed &&
      (liveness?.isLive ?? true);
}
