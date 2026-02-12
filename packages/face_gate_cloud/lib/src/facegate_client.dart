import 'api_key_config.dart';

/// HTTP client for the FaceGate Cloud API.
class FaceGateClient {
  FaceGateClient({required this.config});

  final FaceGateApiConfig config;

  // TODO: Implement HTTP calls to /v1/verify-age, /v1/verify-id, etc.
}
