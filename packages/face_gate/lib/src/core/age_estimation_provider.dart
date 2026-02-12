import 'package:face_gate/face_gate.dart';

/// Core provider interface — implement this to plug in ANY age estimation model.
///
/// Providers can be on-device (TFLite, CoreML, ONNX) or cloud-based
/// (AWS Rekognition, Azure Face, FaceGate Cloud).
abstract class AgeEstimationProvider {
  /// Human-readable name (e.g. "TFLite UTKFace", "AWS Rekognition")
  String get name;

  /// What this provider can do
  ProviderCapabilities get capabilities;

  /// Initialize the provider (load model, authenticate, etc.)
  Future<void> initialize();

  /// Estimate age from a face image
  Future<AgeEstimationResult> estimateAge(FaceImage image);

  /// Optional: liveness check
  Future<LivenessResult?> checkLiveness(FaceImage image) async => null;

  /// Release resources
  Future<void> dispose();
}
