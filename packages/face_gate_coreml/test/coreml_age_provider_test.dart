import 'package:face_gate/face_gate.dart';
import 'package:face_gate_coreml/face_gate_coreml.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CoreMLAgeProvider', () {
    late CoreMLAgeProvider provider;
    final List<MethodCall> log = [];

    setUp(() {
      provider = CoreMLAgeProvider();
      log.clear();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('face_gate_coreml'),
        (MethodCall methodCall) async {
          log.add(methodCall);
          switch (methodCall.method) {
            case 'initialize':
              return null;
            case 'estimateAge':
              return 25.5; // Raw age from model
            case 'dispose':
              return null;
            default:
              return null;
          }
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('face_gate_coreml'),
        null,
      );
    });

    test('name is CoreML', () {
      expect(provider.name, 'CoreML');
    });

    test('capabilities are correct', () {
      expect(provider.capabilities.supportsOnDevice, isTrue);
      expect(provider.capabilities.supportsLiveness, isFalse);
      expect(provider.capabilities.outputType, AgeOutputType.exact);
      expect(
        provider.capabilities.supportedPlatforms,
        containsAll([TargetPlatform.iOS, TargetPlatform.macOS]),
      );
    });

    test('initialize calls platform channel', () async {
      await provider.initialize();

      expect(log, hasLength(1));
      expect(log[0].method, 'initialize');
    });

    test('estimateAge calls platform channel and returns result', () async {
      await provider.initialize();
      final result = await provider.estimateAge(
        FaceImage.fromBytes(Uint8List.fromList([1, 2, 3])),
      );

      expect(log.last.method, 'estimateAge');
      expect(result.estimatedAge, 26); // 25.5 rounds to 26
      expect(result.confidence, 0.85);
      expect(result.providerName, 'CoreML');
    });

    test('estimateAge throws when not initialized', () async {
      expect(
        () => provider.estimateAge(FaceImage.fromBytes(Uint8List(10))),
        throwsA(isA<ProviderInitError>()),
      );
    });

    test('estimateAge throws on null bytes', () async {
      await provider.initialize();

      expect(
        () => provider.estimateAge(FaceImage.fromFile('/path')),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('dispose calls platform channel', () async {
      await provider.initialize();
      await provider.dispose();

      expect(log.last.method, 'dispose');
    });

    test('checkLiveness returns null', () async {
      final result =
          await provider.checkLiveness(FaceImage.fromBytes(Uint8List(10)));
      expect(result, isNull);
    });
  });
}
