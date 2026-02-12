import 'package:flutter/material.dart';
import 'package:face_gate/face_gate.dart';

/// Drop-in widget for face age verification.
///
/// Handles camera access, face detection, age estimation, consent capture,
/// and optional ID document scanning — all in one widget.
class AgeGateWidget extends StatefulWidget {
  const AgeGateWidget({
    super.key,
    required this.minimumAge,
    this.provider,
    this.idProvider,
    this.mode = VerificationMode.faceOnly,
    this.livenessCheck = false,
    this.livenessMode = LivenessMode.passive,
    this.consentText,
    this.maxAttempts = 3,
    this.faceMatchThreshold = 0.85,
    this.acceptedDocuments,
    this.theme,
    this.auditLog = false,
    required this.onVerified,
    required this.onDenied,
    this.onError,
    this.onConsentDeclined,
    this.onDocumentScanFailed,
    this.onFaceMatchFailed,
  });

  final int minimumAge;
  final AgeEstimationProvider? provider;
  final IDVerificationProvider? idProvider;
  final VerificationMode mode;
  final bool livenessCheck;
  final LivenessMode livenessMode;
  final String? consentText;
  final int maxAttempts;
  final double faceMatchThreshold;
  final List<DocumentType>? acceptedDocuments;
  final AgeGateTheme? theme;
  final bool auditLog;
  final ValueChanged<AgeEstimationResult> onVerified;
  final ValueChanged<AgeEstimationResult> onDenied;
  final ValueChanged<AgeGateError>? onError;
  final VoidCallback? onConsentDeclined;
  final ValueChanged<AgeGateError>? onDocumentScanFailed;
  final ValueChanged<AgeGateError>? onFaceMatchFailed;

  @override
  State<AgeGateWidget> createState() => _AgeGateWidgetState();
}

class _AgeGateWidgetState extends State<AgeGateWidget> {
  @override
  Widget build(BuildContext context) {
    // TODO: Implement camera view, face detection, and verification flow
    return const Placeholder();
  }
}
