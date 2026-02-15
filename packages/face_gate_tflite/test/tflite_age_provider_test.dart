import 'package:face_gate/face_gate.dart';
import 'package:face_gate_tflite/face_gate_tflite.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TFLiteAgeProvider', () {
    late TFLiteAgeProvider provider;

    setUp(() {
      provider = TFLiteAgeProvider();
    });

    test('name is TFLite', () {
      expect(provider.name, 'TFLite');
    });

    test('capabilities are correct', () {
      expect(provider.capabilities.supportsOnDevice, isTrue);
      expect(provider.capabilities.supportsLiveness, isFalse);
      expect(provider.capabilities.outputType, AgeOutputType.exact);
      expect(
        provider.capabilities.supportedPlatforms,
        containsAll([TargetPlatform.android, TargetPlatform.linux]),
      );
    });

    test('estimateAge throws when not initialized', () async {
      expect(
        () => provider.estimateAge(FaceImage.fromBytes(Uint8List(10))),
        throwsA(isA<ProviderInitError>()),
      );
    });

    test('dispose is safe to call before initialize', () async {
      // Should not throw
      await provider.dispose();
    });

    test('checkLiveness returns null', () async {
      final result =
          await provider.checkLiveness(FaceImage.fromBytes(Uint8List(10)));
      expect(result, isNull);
    });
  });
}
