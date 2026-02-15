import 'dart:convert';
import 'dart:typed_data';

import 'package:face_gate/face_gate.dart';
import 'package:face_gate_cloud/face_gate_cloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockHttpClient mockHttp;
  late FaceGateClient client;

  const config = FaceGateApiConfig(
    apiKey: 'fg_live_test123',
    baseUrl: 'https://api.facegate.dev',
  );

  final verifyAgeSuccessBody = jsonEncode({
    'age': {'low': 20, 'high': 25, 'estimate': 22},
    'confidence': 0.92,
    'meets_minimum_age': true,
    'minimum_age_checked': 18,
    'liveness': null,
    'provider': 'aws_rekognition',
    'request_id': 'req-001',
    'timestamp': '2026-02-15T10:30:00.000Z',
  });

  final usageSuccessBody = jsonEncode({
    'api_key_prefix': 'fg_live_tes...',
    'tier': 'free',
    'current_period': '2026-02',
    'usage': {'verifications': 42, 'limit': 100},
    'rate_limits': {'per_minute': 10, 'per_day': 100},
  });

  setUp(() {
    mockHttp = MockHttpClient();
    client = FaceGateClient(config: config, httpClient: mockHttp);
  });

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  group('verifyAge', () {
    test('sends correct request format', () async {
      when(() => mockHttp.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
        (_) async => http.Response(verifyAgeSuccessBody, 200),
      );

      final imageBytes = Uint8List.fromList([1, 2, 3]);
      await client.verifyAge(imageBytes: imageBytes, minimumAge: 21);

      final captured = verify(() => mockHttp.post(
            captureAny(),
            headers: captureAny(named: 'headers'),
            body: captureAny(named: 'body'),
          )).captured;

      final uri = captured[0] as Uri;
      expect(uri.toString(), 'https://api.facegate.dev/v1/verify-age');

      final headers = captured[1] as Map<String, String>;
      expect(headers['Authorization'], 'Bearer fg_live_test123');
      expect(headers['Content-Type'], 'application/json');

      final body = jsonDecode(captured[2] as String) as Map<String, dynamic>;
      expect(body['image'], base64Encode([1, 2, 3]));
      expect(body['include_liveness'], false);
      expect(body['minimum_age'], 21);
    });

    test('parses successful response', () async {
      when(() => mockHttp.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
        (_) async => http.Response(verifyAgeSuccessBody, 200),
      );

      final result = await client.verifyAge(
        imageBytes: Uint8List.fromList([1, 2, 3]),
      );

      expect(result.ageEstimate, 22);
      expect(result.ageLow, 20);
      expect(result.ageHigh, 25);
      expect(result.confidence, 0.92);
      expect(result.meetsMinimumAge, isTrue);
    });

    test('throws NoFaceDetectedError on 422 no_face_detected', () async {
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
        () => client.verifyAge(imageBytes: Uint8List.fromList([1])),
        throwsA(isA<NoFaceDetectedError>()),
      );
    });

    test('throws MultipleFacesError on 422 multiple_faces', () async {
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
        () => client.verifyAge(imageBytes: Uint8List.fromList([1])),
        throwsA(isA<MultipleFacesError>()),
      );
    });

    test('throws ProviderInitError on 401', () async {
      when(() => mockHttp.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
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
        () => client.verifyAge(imageBytes: Uint8List.fromList([1])),
        throwsA(isA<ProviderInitError>()),
      );
    });

    test('throws NetworkError on 429', () async {
      when(() => mockHttp.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'error': 'rate_limited',
            'message': 'Rate limit exceeded',
          }),
          429,
        ),
      );

      expect(
        () => client.verifyAge(imageBytes: Uint8List.fromList([1])),
        throwsA(isA<NetworkError>()),
      );
    });

    test('throws NetworkError on 500', () async {
      when(() => mockHttp.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'error': 'internal_error',
            'message': 'Internal server error',
          }),
          500,
        ),
      );

      expect(
        () => client.verifyAge(imageBytes: Uint8List.fromList([1])),
        throwsA(isA<NetworkError>()),
      );
    });

    test('throws NetworkError on connection failure', () async {
      when(() => mockHttp.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenThrow(Exception('Connection refused'));

      expect(
        () => client.verifyAge(imageBytes: Uint8List.fromList([1])),
        throwsA(isA<NetworkError>()),
      );
    });
  });

  group('getUsage', () {
    test('sends correct request format', () async {
      when(() => mockHttp.get(
            any(),
            headers: any(named: 'headers'),
          )).thenAnswer(
        (_) async => http.Response(usageSuccessBody, 200),
      );

      await client.getUsage();

      final captured = verify(() => mockHttp.get(
            captureAny(),
            headers: captureAny(named: 'headers'),
          )).captured;

      final uri = captured[0] as Uri;
      expect(uri.toString(), 'https://api.facegate.dev/v1/usage');

      final headers = captured[1] as Map<String, String>;
      expect(headers['Authorization'], 'Bearer fg_live_test123');
    });

    test('parses successful response', () async {
      when(() => mockHttp.get(
            any(),
            headers: any(named: 'headers'),
          )).thenAnswer(
        (_) async => http.Response(usageSuccessBody, 200),
      );

      final result = await client.getUsage();

      expect(result.tier, 'free');
      expect(result.verifications, 42);
      expect(result.limit, 100);
      expect(result.perMinute, 10);
    });

    test('throws ProviderInitError on 401', () async {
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
        () => client.getUsage(),
        throwsA(isA<ProviderInitError>()),
      );
    });
  });

  group('validateApiKey', () {
    test('delegates to getUsage', () async {
      when(() => mockHttp.get(
            any(),
            headers: any(named: 'headers'),
          )).thenAnswer(
        (_) async => http.Response(usageSuccessBody, 200),
      );

      final result = await client.validateApiKey();
      expect(result.tier, 'free');
    });
  });

  group('Phase 3 stubs', () {
    test('verifyId throws UnimplementedError', () {
      expect(() => client.verifyId(), throwsUnimplementedError);
    });

    test('matchFaces throws UnimplementedError', () {
      expect(() => client.matchFaces(), throwsUnimplementedError);
    });
  });
}
