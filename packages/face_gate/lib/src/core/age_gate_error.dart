/// Errors that can occur during age verification.
sealed class AgeGateError implements Exception {
  const AgeGateError(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No face detected in the image.
class NoFaceDetectedError extends AgeGateError {
  const NoFaceDetectedError() : super('No face detected in image');
}

/// Multiple faces detected when only one is expected.
class MultipleFacesError extends AgeGateError {
  const MultipleFacesError() : super('Multiple faces detected');
}

/// Provider failed to initialize.
class ProviderInitError extends AgeGateError {
  const ProviderInitError(super.message);
}

/// Camera access denied or unavailable.
class CameraError extends AgeGateError {
  const CameraError(super.message);
}

/// Network request failed (cloud providers).
class NetworkError extends AgeGateError {
  const NetworkError(super.message);
}

/// Maximum verification attempts exceeded.
class MaxAttemptsError extends AgeGateError {
  const MaxAttemptsError(super.message);
}

/// Document scan failed.
class DocumentScanError extends AgeGateError {
  const DocumentScanError(super.message);
}

/// Face match between selfie and document failed.
class FaceMatchError extends AgeGateError {
  const FaceMatchError(super.message);
}
