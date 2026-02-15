import 'package:face_gate/face_gate.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAgeEstimationProvider extends Mock implements AgeEstimationProvider {}

class MockIDVerificationProvider extends Mock
    implements IDVerificationProvider {}

class FakeFaceImage extends Fake implements FaceImage {}

void main() {
  late MockAgeEstimationProvider mockAgeProvider;
  late MockIDVerificationProvider mockIdProvider;
  late FaceGateAPI api;

  setUpAll(() {
    registerFallbackValue(FakeFaceImage());
  });

  setUp(() {
    mockAgeProvider = MockAgeEstimationProvider();
    mockIdProvider = MockIDVerificationProvider();

    when(() => mockAgeProvider.name).thenReturn('Mock');
    when(() => mockAgeProvider.capabilities).thenReturn(
      const ProviderCapabilities(
        supportsOnDevice: true,
        supportsLiveness: false,
        supportedPlatforms: [TargetPlatform.android],
        outputType: AgeOutputType.exact,
      ),
    );

    api = FaceGateAPI(
      ageProvider: mockAgeProvider,
      idProvider: mockIdProvider,
      minimumAge: 18,
    );
  });

  group('FaceGateAPI', () {
    test('initialize delegates to providers', () async {
      when(() => mockAgeProvider.initialize()).thenAnswer((_) async {});
      when(() => mockIdProvider.initialize()).thenAnswer((_) async {});

      await api.initialize();

      verify(() => mockAgeProvider.initialize()).called(1);
      verify(() => mockIdProvider.initialize()).called(1);
    });

    test('verifyFromImage delegates to age provider', () async {
      when(() => mockAgeProvider.initialize()).thenAnswer((_) async {});
      when(() => mockIdProvider.initialize()).thenAnswer((_) async {});

      final expectedResult = AgeEstimationResult(
        estimatedAge: 25,
        confidence: 0.85,
        meetsMinimumAge: true,
        minimumAgeChecked: 18,
        timestamp: DateTime.now(),
        providerName: 'Mock',
      );

      when(() => mockAgeProvider.estimateAge(any()))
          .thenAnswer((_) async => expectedResult);

      await api.initialize();
      final result =
          await api.verifyFromImage(FaceImage.fromBytes(Uint8List(10)));

      expect(result.estimatedAge, 25);
      verify(() => mockAgeProvider.estimateAge(any())).called(1);
    });

    test('dispose delegates to providers', () async {
      when(() => mockAgeProvider.initialize()).thenAnswer((_) async {});
      when(() => mockIdProvider.initialize()).thenAnswer((_) async {});
      when(() => mockAgeProvider.dispose()).thenAnswer((_) async {});
      when(() => mockIdProvider.dispose()).thenAnswer((_) async {});

      await api.initialize();
      await api.dispose();

      verify(() => mockAgeProvider.dispose()).called(1);
      verify(() => mockIdProvider.dispose()).called(1);
    });
  });
}
