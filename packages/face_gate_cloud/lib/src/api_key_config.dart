/// Configuration for FaceGate Cloud API authentication.
class FaceGateApiConfig {
  const FaceGateApiConfig({
    required this.apiKey,
    this.baseUrl = 'https://api.facegate.dev',
    this.minimumAge = 18,
  });

  final String apiKey;
  final String baseUrl;

  /// The minimum age threshold to check against (default: 18).
  final int minimumAge;
}
