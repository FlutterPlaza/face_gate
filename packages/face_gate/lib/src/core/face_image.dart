import 'dart:typed_data';

/// Abstraction for an input face image. Supports multiple sources.
class FaceImage {
  /// Create from raw bytes (e.g. camera frame).
  FaceImage.fromBytes(this.bytes) : filePath = null;

  /// Create from a file path.
  FaceImage.fromFile(this.filePath) : bytes = null;

  /// Raw image bytes.
  final Uint8List? bytes;

  /// File path to the image.
  final String? filePath;
}
