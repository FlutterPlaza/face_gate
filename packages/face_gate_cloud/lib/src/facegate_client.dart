import 'dart:convert';
import 'dart:typed_data';

import 'package:face_gate/face_gate.dart';
import 'package:http/http.dart' as http;

import 'api_key_config.dart';
import 'api_response_models.dart';

/// HTTP client for the FaceGate Cloud API.
///
/// Accepts an [http.Client] via constructor for testability and web
/// compatibility. All methods map HTTP errors to [AgeGateError] subtypes.
class FaceGateClient {
  FaceGateClient({
    required this.config,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final FaceGateApiConfig config;
  final http.Client _http;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer ${config.apiKey}',
        'Content-Type': 'application/json',
      };

  /// Validates the API key by calling GET /v1/usage.
  ///
  /// Throws [ProviderInitError] on 401, [NetworkError] on other failures.
  Future<UsageResponse> validateApiKey() async {
    return getUsage();
  }

  /// Calls POST /v1/verify-age with the given image.
  ///
  /// Throws:
  /// - [NoFaceDetectedError] on 422 with `no_face_detected`
  /// - [MultipleFacesError] on 422 with `multiple_faces`
  /// - [ProviderInitError] on 401
  /// - [NetworkError] on 429 or 5xx
  Future<VerifyAgeResponse> verifyAge({
    required Uint8List imageBytes,
    bool includeLiveness = false,
    int minimumAge = 18,
  }) async {
    final uri = Uri.parse('${config.baseUrl}/v1/verify-age');
    final body = jsonEncode({
      'image': base64Encode(imageBytes),
      'include_liveness': includeLiveness,
      'minimum_age': minimumAge,
    });

    final http.Response response;
    try {
      response = await _http.post(uri, headers: _headers, body: body);
    } catch (e) {
      throw NetworkError('Request failed: $e');
    }

    if (response.statusCode == 200) {
      return VerifyAgeResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    _throwForStatus(response);
  }

  /// Calls GET /v1/usage to retrieve current usage statistics.
  ///
  /// Throws [ProviderInitError] on 401, [NetworkError] on other failures.
  Future<UsageResponse> getUsage() async {
    final uri = Uri.parse('${config.baseUrl}/v1/usage');

    final http.Response response;
    try {
      response = await _http.get(uri, headers: _headers);
    } catch (e) {
      throw NetworkError('Request failed: $e');
    }

    if (response.statusCode == 200) {
      return UsageResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    _throwForStatus(response);
  }

  /// Stub for Phase 3 — ID document verification.
  Future<void> verifyId() {
    throw UnimplementedError('verifyId() will be available in Phase 3');
  }

  /// Stub for Phase 3 — face matching.
  Future<void> matchFaces() {
    throw UnimplementedError('matchFaces() will be available in Phase 3');
  }

  /// Closes the underlying HTTP client.
  void close() {
    _http.close();
  }

  /// Maps HTTP error responses to [AgeGateError] subtypes.
  Never _throwForStatus(http.Response response) {
    final Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw NetworkError(
        'HTTP ${response.statusCode}: ${response.reasonPhrase}',
      );
    }

    final error = body['error'] as String? ?? '';

    switch (response.statusCode) {
      case 401:
        throw ProviderInitError(
          body['message'] as String? ?? 'Invalid API key',
        );
      case 422:
        if (error == 'no_face_detected') {
          throw const NoFaceDetectedError();
        }
        if (error == 'multiple_faces') {
          throw const MultipleFacesError();
        }
        throw NetworkError(
          body['message'] as String? ?? 'Unprocessable entity',
        );
      case 429:
        throw NetworkError(
          body['message'] as String? ?? 'Rate limit exceeded',
        );
      default:
        throw NetworkError(
          'HTTP ${response.statusCode}: '
          '${body['message'] ?? response.reasonPhrase}',
        );
    }
  }
}
