/// Types of auditable events in the face verification flow.
enum AuditEventType {
  consentGiven,
  consentDeclined,
  verificationStarted,
  verificationSuccess,
  verificationDenied,
  verificationError,
  providerInitialized,
  providerDisposed,
  cameraStarted,
  cameraStopped,
}

/// A single audit event with timestamp and optional metadata.
class AuditEvent {
  AuditEvent({
    required this.type,
    this.message,
    this.metadata,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  final AuditEventType type;
  final String? message;
  final Map<String, dynamic>? metadata;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'timestamp': timestamp.toIso8601String(),
        if (message != null) 'message': message,
        if (metadata != null) 'metadata': metadata,
      };
}

/// In-memory ring-buffer audit logger for verification events.
///
/// Records events for compliance and debugging. No PII is stored.
class AuditLogger {
  AuditLogger({this.maxEvents = 1000});

  final int maxEvents;
  final List<AuditEvent> _events = [];
  bool enabled = true;

  /// All recorded events (oldest first).
  List<AuditEvent> get events => List.unmodifiable(_events);

  /// Log an event by type with an optional message and metadata.
  void log(
    AuditEventType type, {
    String? message,
    Map<String, dynamic>? metadata,
  }) {
    if (!enabled) return;
    logEvent(AuditEvent(type: type, message: message, metadata: metadata));
  }

  /// Log a pre-built [AuditEvent].
  void logEvent(AuditEvent event) {
    if (!enabled) return;
    _events.add(event);
    while (_events.length > maxEvents) {
      _events.removeAt(0);
    }
  }

  /// Export all events as a JSON-serializable list.
  List<Map<String, dynamic>> export() =>
      _events.map((e) => e.toJson()).toList();

  /// Clear all recorded events.
  void clear() => _events.clear();
}
