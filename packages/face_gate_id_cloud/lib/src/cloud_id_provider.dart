import 'package:face_gate/face_gate.dart';
import 'package:face_gate_cloud/face_gate_cloud.dart';
import 'package:flutter/foundation.dart';

/// Cloud-based ID verification via FaceGate Cloud API.
class FaceGateCloudIDProvider implements IDVerificationProvider {
  FaceGateCloudIDProvider({required this.config});

  final FaceGateApiConfig config;

  @override
  String get name => 'FaceGate Cloud ID';

  @override
  IDProviderCapabilities get capabilities => IDProviderCapabilities(
        supportsOnDevice: false,
        supportsMRZ: true,
        supportsBarcode: true,
        supportsNFC: false,
        supportsTamperDetection: true,
        supportedDocuments: DocumentType.values,
        supportedPlatforms: TargetPlatform.values.toList(),
      );

  @override
  Future<void> initialize() async {
    // TODO: Validate API key
  }

  @override
  Future<DocumentScanResult> scanDocument(FaceImage documentImage) async {
    // TODO: Call /v1/verify-id
    throw UnimplementedError();
  }

  @override
  Future<FaceMatchResult> matchFaces({
    required FaceImage selfie,
    required FaceImage documentPhoto,
  }) async {
    // TODO: Call /v1/match-faces
    throw UnimplementedError();
  }

  @override
  Future<void> dispose() async {}
}
