import 'dart:typed_data';

import 'package:face_gate/face_gate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('ImageUtils', () {
    group('normalizeToFloat32', () {
      test('returns correct shape [1, 200, 200, 3]', () {
        final image = img.Image(width: 200, height: 200);
        final result = ImageUtils.normalizeToFloat32(image);

        expect(result.length, 1 * 200 * 200 * 3);
      });

      test('normalizes pixel values to [-1, 1] range', () {
        // Create image with known pixel values
        final image = img.Image(width: 1, height: 1);
        image.setPixelRgb(0, 0, 0, 127, 255);

        final result = ImageUtils.normalizeToFloat32(image);

        // (0 - 127.5) / 127.5 ≈ -1.0
        expect(result[0], closeTo(-1.0, 0.01));
        // (127 - 127.5) / 127.5 ≈ -0.004
        expect(result[1], closeTo(-0.004, 0.01));
        // (255 - 127.5) / 127.5 ≈ 1.0
        expect(result[2], closeTo(1.0, 0.01));
      });
    });

    group('bgra8888ToRgb', () {
      test('converts BGRA to RGB', () {
        // BGRA: Blue=10, Green=20, Red=30, Alpha=255
        final bgra = Uint8List.fromList([10, 20, 30, 255]);
        final rgb = ImageUtils.bgra8888ToRgb(bgra, 1, 1);

        expect(rgb[0], 30); // R
        expect(rgb[1], 20); // G
        expect(rgb[2], 10); // B
      });

      test('handles multiple pixels', () {
        final bgra = Uint8List.fromList([
          10, 20, 30, 255, // pixel 0
          40, 50, 60, 255, // pixel 1
        ]);
        final rgb = ImageUtils.bgra8888ToRgb(bgra, 2, 1);

        expect(rgb.length, 6);
        expect(rgb[0], 30); // pixel 0 R
        expect(rgb[3], 60); // pixel 1 R
      });
    });

    group('resizeToModelInput', () {
      test('resizes to 200x200', () {
        final image = img.Image(width: 640, height: 480);
        final resized = ImageUtils.resizeToModelInput(image);

        expect(resized.width, 200);
        expect(resized.height, 200);
      });

      test('handles already correct size', () {
        final image = img.Image(width: 200, height: 200);
        final resized = ImageUtils.resizeToModelInput(image);

        expect(resized.width, 200);
        expect(resized.height, 200);
      });
    });

    group('preprocessFaceImage', () {
      test('full pipeline produces correct output length', () {
        // Create a small test PNG
        final image = img.Image(width: 100, height: 100);
        for (var y = 0; y < 100; y++) {
          for (var x = 0; x < 100; x++) {
            image.setPixelRgb(x, y, 128, 128, 128);
          }
        }
        final bytes = Uint8List.fromList(img.encodePng(image));

        final result = ImageUtils.preprocessFaceImage(bytes);
        expect(result.length, 1 * 200 * 200 * 3);
      });

      test('throws on invalid image data', () {
        final invalidBytes = Uint8List.fromList([0, 1, 2, 3]);
        expect(
          () => ImageUtils.preprocessFaceImage(invalidBytes),
          throwsA(isA<ArgumentError>()),
        );
      });
    });

    group('preprocessCameraFrame', () {
      test('throws on unsupported format', () {
        expect(
          () => ImageUtils.preprocessCameraFrame(
            format: 'nv21',
            width: 1,
            height: 1,
            planes: [Uint8List(1)],
          ),
          throwsA(isA<ArgumentError>()),
        );
      });
    });

    group('yuv420ToRgb', () {
      test('produces correct output length', () {
        const width = 4;
        const height = 4;
        final y = Uint8List(width * height);
        final u = Uint8List((width ~/ 2) * (height ~/ 2));
        final v = Uint8List((width ~/ 2) * (height ~/ 2));

        final rgb = ImageUtils.yuv420ToRgb(
          yPlane: y,
          uPlane: u,
          vPlane: v,
          width: width,
          height: height,
          yRowStride: width,
          uvRowStride: width ~/ 2,
          uvPixelStride: 1,
        );

        expect(rgb.length, width * height * 3);
      });
    });
  });
}
