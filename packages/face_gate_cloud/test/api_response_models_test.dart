import 'package:face_gate_cloud/face_gate_cloud.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VerifyAgeResponse', () {
    test('parses full JSON with liveness', () {
      final json = {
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
        'request_id': 'abc-123',
        'timestamp': '2026-02-15T10:30:00.000Z',
      };

      final response = VerifyAgeResponse.fromJson(json);

      expect(response.ageLow, 20);
      expect(response.ageHigh, 25);
      expect(response.ageEstimate, 22);
      expect(response.confidence, 0.92);
      expect(response.meetsMinimumAge, isTrue);
      expect(response.minimumAgeChecked, 18);
      expect(response.liveness, isNotNull);
      expect(response.liveness!.isLive, isTrue);
      expect(response.liveness!.confidence, 0.97);
      expect(response.liveness!.spoofType, isNull);
      expect(response.provider, 'aws_rekognition');
      expect(response.requestId, 'abc-123');
      expect(response.timestamp, DateTime.utc(2026, 2, 15, 10, 30));
    });

    test('parses JSON without liveness', () {
      final json = {
        'age': {'low': 30, 'high': 35, 'estimate': 32},
        'confidence': 0.88,
        'meets_minimum_age': true,
        'minimum_age_checked': 21,
        'liveness': null,
        'provider': 'aws_rekognition',
        'request_id': 'def-456',
        'timestamp': '2026-01-01T00:00:00.000Z',
      };

      final response = VerifyAgeResponse.fromJson(json);

      expect(response.ageEstimate, 32);
      expect(response.liveness, isNull);
      expect(response.minimumAgeChecked, 21);
    });
  });

  group('LivenessResponse', () {
    test('parses live face', () {
      final json = {
        'is_live': true,
        'confidence': 0.95,
        'spoof_type': null,
      };

      final response = LivenessResponse.fromJson(json);

      expect(response.isLive, isTrue);
      expect(response.confidence, 0.95);
      expect(response.spoofType, isNull);
    });

    test('parses spoofed face', () {
      final json = {
        'is_live': false,
        'confidence': 0.12,
        'spoof_type': 'photo',
      };

      final response = LivenessResponse.fromJson(json);

      expect(response.isLive, isFalse);
      expect(response.confidence, 0.12);
      expect(response.spoofType, 'photo');
    });
  });

  group('UsageResponse', () {
    test('parses usage JSON', () {
      final json = {
        'api_key_prefix': 'fg_live_abc...',
        'tier': 'free',
        'current_period': '2026-02',
        'usage': {'verifications': 42, 'limit': 100},
        'rate_limits': {'per_minute': 10, 'per_day': 100},
      };

      final response = UsageResponse.fromJson(json);

      expect(response.apiKeyPrefix, 'fg_live_abc...');
      expect(response.tier, 'free');
      expect(response.currentPeriod, '2026-02');
      expect(response.verifications, 42);
      expect(response.limit, 100);
      expect(response.perMinute, 10);
      expect(response.perDay, 100);
    });
  });

  group('ApiErrorResponse', () {
    test('parses error with request_id', () {
      final json = {
        'error': 'no_face_detected',
        'message': 'No face was detected in the image',
        'request_id': 'err-789',
      };

      final response = ApiErrorResponse.fromJson(json);

      expect(response.error, 'no_face_detected');
      expect(response.message, 'No face was detected in the image');
      expect(response.requestId, 'err-789');
    });

    test('parses error without request_id', () {
      final json = {
        'error': 'unauthorized',
        'message': 'Invalid API key',
      };

      final response = ApiErrorResponse.fromJson(json);

      expect(response.error, 'unauthorized');
      expect(response.message, 'Invalid API key');
      expect(response.requestId, isNull);
    });
  });
}
