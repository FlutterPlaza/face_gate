/// Response models for the FaceGate Cloud API.
library;

/// Parsed response from POST /v1/verify-age.
class VerifyAgeResponse {
  const VerifyAgeResponse({
    required this.ageLow,
    required this.ageHigh,
    required this.ageEstimate,
    required this.confidence,
    required this.meetsMinimumAge,
    required this.minimumAgeChecked,
    this.liveness,
    required this.provider,
    required this.requestId,
    required this.timestamp,
  });

  factory VerifyAgeResponse.fromJson(Map<String, dynamic> json) {
    final age = json['age'] as Map<String, dynamic>;
    return VerifyAgeResponse(
      ageLow: age['low'] as int,
      ageHigh: age['high'] as int,
      ageEstimate: age['estimate'] as int,
      confidence: (json['confidence'] as num).toDouble(),
      meetsMinimumAge: json['meets_minimum_age'] as bool,
      minimumAgeChecked: json['minimum_age_checked'] as int,
      liveness: json['liveness'] != null
          ? LivenessResponse.fromJson(
              json['liveness'] as Map<String, dynamic>)
          : null,
      provider: json['provider'] as String,
      requestId: json['request_id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  final int ageLow;
  final int ageHigh;
  final int ageEstimate;
  final double confidence;
  final bool meetsMinimumAge;
  final int minimumAgeChecked;
  final LivenessResponse? liveness;
  final String provider;
  final String requestId;
  final DateTime timestamp;
}

/// Liveness sub-response within a verify-age result.
class LivenessResponse {
  const LivenessResponse({
    required this.isLive,
    required this.confidence,
    this.spoofType,
  });

  factory LivenessResponse.fromJson(Map<String, dynamic> json) {
    return LivenessResponse(
      isLive: json['is_live'] as bool,
      confidence: (json['confidence'] as num).toDouble(),
      spoofType: json['spoof_type'] as String?,
    );
  }

  final bool isLive;
  final double confidence;
  final String? spoofType;
}

/// Parsed response from GET /v1/usage.
class UsageResponse {
  const UsageResponse({
    required this.apiKeyPrefix,
    required this.tier,
    required this.currentPeriod,
    required this.verifications,
    required this.limit,
    required this.perMinute,
    required this.perDay,
  });

  factory UsageResponse.fromJson(Map<String, dynamic> json) {
    final usage = json['usage'] as Map<String, dynamic>;
    final rateLimits = json['rate_limits'] as Map<String, dynamic>;
    return UsageResponse(
      apiKeyPrefix: json['api_key_prefix'] as String,
      tier: json['tier'] as String,
      currentPeriod: json['current_period'] as String,
      verifications: usage['verifications'] as int,
      limit: usage['limit'] as int,
      perMinute: rateLimits['per_minute'] as int,
      perDay: rateLimits['per_day'] as int,
    );
  }

  final String apiKeyPrefix;
  final String tier;
  final String currentPeriod;
  final int verifications;
  final int limit;
  final int perMinute;
  final int perDay;
}

/// Parsed error response from the API.
class ApiErrorResponse {
  const ApiErrorResponse({
    required this.error,
    required this.message,
    this.requestId,
  });

  factory ApiErrorResponse.fromJson(Map<String, dynamic> json) {
    return ApiErrorResponse(
      error: json['error'] as String,
      message: json['message'] as String,
      requestId: json['request_id'] as String?,
    );
  }

  final String error;
  final String message;
  final String? requestId;
}
