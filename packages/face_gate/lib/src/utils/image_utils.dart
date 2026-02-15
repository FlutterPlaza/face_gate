import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Utilities for image preprocessing: decode, resize, normalize for model input.
class ImageUtils {
  ImageUtils._();

  /// Model input dimensions.
  static const int modelWidth = 200;
  static const int modelHeight = 200;
  static const int modelChannels = 3;

  /// Convert YUV420 camera planes (Android) to RGB bytes.
  ///
  /// Expects 3 planes: Y, U, V with standard row strides.
  static Uint8List yuv420ToRgb({
    required Uint8List yPlane,
    required Uint8List uPlane,
    required Uint8List vPlane,
    required int width,
    required int height,
    required int yRowStride,
    required int uvRowStride,
    required int uvPixelStride,
  }) {
    final rgb = Uint8List(width * height * 3);
    var index = 0;

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final yIndex = y * yRowStride + x;
        final uvIndex = (y >> 1) * uvRowStride + (x >> 1) * uvPixelStride;

        final yValue = yPlane[yIndex];
        final uValue = uPlane[uvIndex];
        final vValue = vPlane[uvIndex];

        var r = (yValue + 1.370705 * (vValue - 128)).round();
        var g = (yValue - 0.337633 * (uValue - 128) - 0.698001 * (vValue - 128))
            .round();
        var b = (yValue + 1.732446 * (uValue - 128)).round();

        rgb[index++] = r.clamp(0, 255);
        rgb[index++] = g.clamp(0, 255);
        rgb[index++] = b.clamp(0, 255);
      }
    }
    return rgb;
  }

  /// Convert BGRA8888 camera frames (iOS) to RGB bytes.
  static Uint8List bgra8888ToRgb(Uint8List bgra, int width, int height) {
    final rgb = Uint8List(width * height * 3);
    var rgbIndex = 0;

    for (var i = 0; i < bgra.length; i += 4) {
      rgb[rgbIndex++] = bgra[i + 2]; // R
      rgb[rgbIndex++] = bgra[i + 1]; // G
      rgb[rgbIndex++] = bgra[i]; // B
    }
    return rgb;
  }

  /// Resize an [img.Image] to model input size (200x200).
  static img.Image resizeToModelInput(img.Image image) {
    return img.copyResize(
      image,
      width: modelWidth,
      height: modelHeight,
      interpolation: img.Interpolation.linear,
    );
  }

  /// Normalize pixel values to Float32 in range [-1, 1].
  ///
  /// Returns a flat [Float32List] of shape [1, 200, 200, 3].
  static Float32List normalizeToFloat32(img.Image image) {
    final buffer = Float32List(1 * modelHeight * modelWidth * modelChannels);
    var index = 0;

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        buffer[index++] = (pixel.r - 127.5) / 127.5;
        buffer[index++] = (pixel.g - 127.5) / 127.5;
        buffer[index++] = (pixel.b - 127.5) / 127.5;
      }
    }
    return buffer;
  }

  /// Full pipeline: decode encoded image bytes → resize → normalize.
  ///
  /// Accepts any format supported by the `image` package (JPEG, PNG, etc.).
  static Float32List preprocessFaceImage(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw ArgumentError('Failed to decode image bytes');
    }
    final resized = resizeToModelInput(decoded);
    return normalizeToFloat32(resized);
  }

  /// Platform-aware pipeline from raw camera planes.
  ///
  /// [format] should be 'yuv420' (Android) or 'bgra8888' (iOS).
  static Float32List preprocessCameraFrame({
    required String format,
    required int width,
    required int height,
    required List<Uint8List> planes,
    int yRowStride = 0,
    int uvRowStride = 0,
    int uvPixelStride = 0,
  }) {
    Uint8List rgb;

    switch (format) {
      case 'yuv420':
        rgb = yuv420ToRgb(
          yPlane: planes[0],
          uPlane: planes[1],
          vPlane: planes[2],
          width: width,
          height: height,
          yRowStride: yRowStride,
          uvRowStride: uvRowStride,
          uvPixelStride: uvPixelStride,
        );
      case 'bgra8888':
        rgb = bgra8888ToRgb(planes[0], width, height);
      default:
        throw ArgumentError('Unsupported camera format: $format');
    }

    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: rgb.buffer,
      order: img.ChannelOrder.rgb,
      numChannels: 3,
    );
    final resized = resizeToModelInput(image);
    return normalizeToFloat32(resized);
  }
}
