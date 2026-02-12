/// Result of a liveness (anti-spoofing) check.
class LivenessResult {
  const LivenessResult({
    required this.isLive,
    required this.confidence,
    this.spoofType,
  });

  /// Whether the subject is a live person.
  final bool isLive;

  /// Confidence score from 0.0 to 1.0.
  final double confidence;

  /// Detected spoof type if not live: "photo", "mask", "screen", or null.
  final String? spoofType;
}
