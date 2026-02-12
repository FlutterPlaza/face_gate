import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';

/// Provider for ID document scanning + face matching.
///
/// Separate from [AgeEstimationProvider]. Can be used together for
/// ID + Face verification mode, or omitted for face-only mode.
abstract class IDVerificationProvider {
  String get name;
  IDProviderCapabilities get capabilities;

  Future<void> initialize();

  /// Scan and extract data from an ID document image.
  Future<DocumentScanResult> scanDocument(FaceImage documentImage);

  /// Compare a selfie face against the document's photo.
  Future<FaceMatchResult> matchFaces({
    required FaceImage selfie,
    required FaceImage documentPhoto,
  });

  Future<void> dispose();
}

/// Capabilities specific to ID verification providers.
class IDProviderCapabilities {
  const IDProviderCapabilities({
    required this.supportsOnDevice,
    this.supportsMRZ = false,
    this.supportsBarcode = false,
    this.supportsNFC = false,
    this.supportsTamperDetection = false,
    required this.supportedDocuments,
    required this.supportedPlatforms,
  });

  final bool supportsOnDevice;
  final bool supportsMRZ;
  final bool supportsBarcode;
  final bool supportsNFC;
  final bool supportsTamperDetection;
  final List<DocumentType> supportedDocuments;
  final List<TargetPlatform> supportedPlatforms;
}

/// Types of identity documents supported.
enum DocumentType {
  passport,
  driversLicense,
  nationalId,
  residencePermit,
}

/// Verification mode for the AgeGateWidget.
enum VerificationMode {
  /// Face-only age estimation (default).
  faceOnly,

  /// ID document scan + face matching (premium).
  idAndFace,
}

/// Liveness check mode.
enum LivenessMode {
  /// No liveness check.
  none,

  /// Passive liveness (single frame analysis).
  passive,

  /// Active liveness (user performs action: blink, head turn).
  active,
}
