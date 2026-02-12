import 'package:face_gate/face_gate.dart';

/// Imperative API for face age verification.
///
/// Use this for custom UIs or non-widget-based flows.
class FaceGateAPI {
  FaceGateAPI({
    required this.ageProvider,
    this.idProvider,
    required this.minimumAge,
  });

  final AgeEstimationProvider ageProvider;
  final IDVerificationProvider? idProvider;
  final int minimumAge;

  bool _initialized = false;

  /// Initialize all providers.
  Future<void> initialize() async {
    await ageProvider.initialize();
    await idProvider?.initialize();
    _initialized = true;
  }

  /// Estimate age from a face image.
  Future<AgeEstimationResult> verifyFromImage(FaceImage image) async {
    assert(_initialized, 'Call initialize() first');
    return ageProvider.estimateAge(image);
  }

  /// Scan a document and verify age from DOB.
  Future<DocumentScanResult> scanDocument(FaceImage documentImage) async {
    assert(_initialized, 'Call initialize() first');
    assert(idProvider != null, 'idProvider required for document scanning');
    return idProvider!.scanDocument(documentImage);
  }

  /// Match a selfie against a document photo.
  Future<FaceMatchResult> matchFaces({
    required FaceImage selfie,
    required FaceImage documentPhoto,
  }) async {
    assert(_initialized, 'Call initialize() first');
    assert(idProvider != null, 'idProvider required for face matching');
    return idProvider!.matchFaces(selfie: selfie, documentPhoto: documentPhoto);
  }

  /// Release all resources.
  Future<void> dispose() async {
    await ageProvider.dispose();
    await idProvider?.dispose();
    _initialized = false;
  }
}
