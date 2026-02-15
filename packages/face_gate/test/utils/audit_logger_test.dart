import 'package:face_gate/face_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AuditLogger logger;

  setUp(() {
    logger = AuditLogger();
  });

  group('AuditLogger', () {
    test('logs events', () {
      logger.log(AuditEventType.consentGiven);
      logger.log(AuditEventType.verificationStarted, message: 'attempt 1');

      expect(logger.events, hasLength(2));
      expect(logger.events[0].type, AuditEventType.consentGiven);
      expect(logger.events[1].type, AuditEventType.verificationStarted);
      expect(logger.events[1].message, 'attempt 1');
    });

    test('respects maxEvents limit', () {
      final smallLogger = AuditLogger(maxEvents: 3);

      for (var i = 0; i < 5; i++) {
        smallLogger
            .log(AuditEventType.verificationStarted, metadata: {'index': i});
      }

      expect(smallLogger.events, hasLength(3));
      expect(smallLogger.events[0].metadata!['index'], 2);
      expect(smallLogger.events[2].metadata!['index'], 4);
    });

    test('does not log when disabled', () {
      logger.enabled = false;
      logger.log(AuditEventType.consentGiven);

      expect(logger.events, isEmpty);
    });

    test('resumes logging when re-enabled', () {
      logger.enabled = false;
      logger.log(AuditEventType.consentGiven);

      logger.enabled = true;
      logger.log(AuditEventType.verificationStarted);

      expect(logger.events, hasLength(1));
      expect(logger.events[0].type, AuditEventType.verificationStarted);
    });

    test('export returns JSON-serializable list', () {
      logger.log(AuditEventType.consentGiven);
      logger.log(AuditEventType.verificationSuccess, metadata: {'age': 25});

      final exported = logger.export();
      expect(exported, hasLength(2));
      expect(exported[0]['type'], 'consentGiven');
      expect(exported[1]['type'], 'verificationSuccess');
      expect(exported[1]['metadata'], {'age': 25});
      expect(exported[0].containsKey('timestamp'), isTrue);
    });

    test('clear removes all events', () {
      logger.log(AuditEventType.consentGiven);
      logger.log(AuditEventType.verificationStarted);
      expect(logger.events, hasLength(2));

      logger.clear();
      expect(logger.events, isEmpty);
    });

    test('logEvent adds pre-built event', () {
      final event = AuditEvent(
        type: AuditEventType.providerInitialized,
        message: 'TFLite loaded',
      );
      logger.logEvent(event);

      expect(logger.events, hasLength(1));
      expect(logger.events[0].message, 'TFLite loaded');
    });
  });

  group('AuditEvent', () {
    test('toJson includes all fields', () {
      final event = AuditEvent(
        type: AuditEventType.verificationError,
        message: 'no face',
        metadata: {'code': 'NO_FACE'},
        timestamp: DateTime(2024, 1, 15, 10, 30),
      );

      final json = event.toJson();
      expect(json['type'], 'verificationError');
      expect(json['message'], 'no face');
      expect(json['metadata'], {'code': 'NO_FACE'});
      expect(json['timestamp'], '2024-01-15T10:30:00.000');
    });

    test('toJson omits null message and metadata', () {
      final event = AuditEvent(type: AuditEventType.consentGiven);

      final json = event.toJson();
      expect(json.containsKey('message'), isFalse);
      expect(json.containsKey('metadata'), isFalse);
    });
  });
}
