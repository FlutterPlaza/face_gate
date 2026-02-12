/// Result of comparing a selfie face against a document photo.
class FaceMatchResult {
  const FaceMatchResult({
    required this.isMatch,
    required this.confidence,
    required this.threshold,
  });

  final bool isMatch;
  final double confidence;
  final double threshold;
}
