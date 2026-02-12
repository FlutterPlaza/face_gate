/// Configuration for FaceGate Cloud API authentication.
class FaceGateApiConfig {
  const FaceGateApiConfig({
    required this.apiKey,
    this.baseUrl = 'https://api.facegate.dev',
  });

  final String apiKey;
  final String baseUrl;
}
