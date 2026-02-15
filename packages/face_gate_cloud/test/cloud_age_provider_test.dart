import 'dart:convert';

import 'package:face_gate/face_gate.dart';
import 'package:face_gate_cloud/face_gate_cloud.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockHttpClient mockHttp;
  late FaceGateClient faceGateClient;
  late FaceGateCloudProvider provider;

  const config = FaceGateApiConfig(
    apiKey: 'fg_live_test123',
    baseUrl: 'https://api.facegate.dev',
  );

  final usageBody = jsonEncode({
    'api_key_prefix': 'fg_live_tes...',
    'tier': 'free',
    'current_period': '2026-02',
    'usage': {'verifications': 0, 'limit': 100},
    'rate_limits': {'per_minute': 10, 'per_day': 100},
  });

  final verifyAgeBody = jsonEncode({
    'age': {'low': 20, 'high': 25, 'estimate': 22},
    'confidence': 0.92,
    'meets_minimum_age': true,
    'minimum_age_checked': 18,
    'liveness': null,
    'provider': 'aws_rekognition',
    'request_id': 'req-001',
    'timestamp': '2026-02-15T10:30:00.000Z',
  });

  final verifyAgeWithLivenessBody = jsonEncode({
    'age': {'low': 20, 'high': 25, 'estimate': 22},
    'confidence': 0.92,
    'meets_minimum_age': true,
    'minimum_age_checked': 18,
    'liveness': {
      'is_live': true,
      'confidence': 0.97,
      'spoof_type': null,
    },
    'provider': 'aws_rekognition',
    'request_id': 'req-002',
    'timestamp': '2026-02-15T10:31:00.000Z',
  });

  setUp(() {
    mockHttp = MockHttpClient();
    faceGateClient = FaceGateClient(config: config, httpClient: mockHttp);
    provider = FaceGateCloudProvider(config: config, client: faceGateClient);
  });

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  group('FaceGateCloudProvider', () {
    test('name is FaceGate Cloud', () {
      expect(provider.name, 'FaceGate Cloud');
    });

    test('capabilities are correct', () {
      expect(provider.capabilities.supportsOnDevice, isFalse);
      expect(provider.capabilities.supportsLiveness, isTrue);
      expect(provider.capabilities.supportsBatchProcessing, isTrue);
      expect(provider.capabilities.outputType, AgeOutputType.exact);
      expect(
        provider.capabilities.supportedPlatforms,
        containsAll(TargetPlatform.values),
      );
    });

    test('estimateAge throws when not initialized', () async {
      expect(
        () => provider.estimateAge(FaceImage.fromBytes(Uint8List(10))),
        throwsA(isA<ProviderInitError>()),
      );
    });

    test('checkLiveness throws when not initialized', () async {
      expect(
        () => provider.checkLiveness(FaceImage.fromBytes(Uint8List(10))),
        throwsA(isA<ProviderInitError>()),
      );
    });

    group('after initialization', () {
      setUp(() async {
        // Mock the validateApiKey (GET /v1/usage) call
        when(() => mockHttp.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer(
          (_) async => http.Response(usageBody, 200),
        );
        await provider.initialize();
      });

      test('initialize is idempotent', () async {
        // Second call should not throw or make another HTTP request
        await provider.initialize();
        verify(() => mockHttp.get(
              any(),
              headers: any(named: 'headers'),
            )).called(1); // Only one call from setUp
      });

      test('estimateAge returns correct result', () async {
        when(() => mockHttp.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer(
          (_) async => http.Response(verifyAgeBody, 200),
        );

        final result = await provider.estimateAge(
          FaceImage.fromBytes(Uint8List.fromList([1, 2, 3])),
        );

        expect(result.estimatedAge, 22);
        expect(result.ageRange, isNotNull);
        expect(result.ageRange!.min, 20);
        expect(result.ageRange!.max, 25);
        expect(result.confidence, 0.92);
        expect(result.meetsMinimumAge, isTrue);
        expect(result.minimumAgeChecked, 18);
        expect(result.providerName, 'FaceGate Cloud');
        expect(result.liveness, isNull);
      });

      test('checkLiveness returns liveness result', () async {
        when(() => mockHttp.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer(
          (_) async => http.Response(verifyAgeWithLivenessBody, 200),
        );

        final result = await provider.checkLiveness(
          FaceImage.fromBytes(Uint8List.fromList([1, 2, 3])),
        );

        expect(result, isNotNull);
        expect(result!.isLive, isTrue);
        expect(result.confidence, 0.97);
        expect(result.spoofType, isNull);
      });

      test('estimateAge maps NoFaceDetectedError', () async {
        when(() => mockHttp.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              'error': 'no_face_detected',
              'message': 'No face detected',
            }),
            422,
          ),
        );

        expect(
          () => provider.estimateAge(
            FaceImage.fromBytes(Uint8List.fromList([1])),
          ),
          throwsA(isA<NoFaceDetectedError>()),
        );
      });

      test('estimateAge maps MultipleFacesError', () async {
        when(() => mockHttp.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              'error': 'multiple_faces',
              'message': 'Multiple faces detected',
            }),
            422,
          ),
        );

        expect(
          () => provider.estimateAge(
            FaceImage.fromBytes(Uint8List.fromList([1])),
          ),
          throwsA(isA<MultipleFacesError>()),
        );
      });
    });

    test('initialize throws ProviderInitError on invalid key', () async {
      when(() => mockHttp.get(
            any(),
            headers: any(named: 'headers'),
          )).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'error': 'unauthorized',
            'message': 'Invalid API key',
          }),
          401,
        ),
      );

      expect(
        () => provider.initialize(),
        throwsA(isA<ProviderInitError>()),
      );
    });

    test('dispose is safe to call', () async {
      // Should not throw
      await provider.dispose();
    });
  });
}
