import 'package:flutter/material.dart';
import 'package:face_gate/face_gate.dart';

/// Multi-step widget flow for ID + Face verification.
///
/// Steps: Consent -> Document Capture -> OCR -> Selfie -> Face Match -> Result
class IDVerificationFlow extends StatefulWidget {
  const IDVerificationFlow({
    super.key,
    required this.minimumAge,
    required this.idProvider,
    this.ageProvider,
    this.acceptedDocuments,
    this.faceMatchThreshold = 0.85,
    this.livenessMode = LivenessMode.passive,
    this.consentText,
    this.theme,
    required this.onVerified,
    required this.onDenied,
    this.onError,
  });

  final int minimumAge;
  final IDVerificationProvider idProvider;
  final AgeEstimationProvider? ageProvider;
  final List<DocumentType>? acceptedDocuments;
  final double faceMatchThreshold;
  final LivenessMode livenessMode;
  final String? consentText;
  final AgeGateTheme? theme;
  final ValueChanged<IDVerificationResult> onVerified;
  final ValueChanged<IDVerificationResult> onDenied;
  final ValueChanged<AgeGateError>? onError;

  @override
  State<IDVerificationFlow> createState() => _IDVerificationFlowState();
}

class _IDVerificationFlowState extends State<IDVerificationFlow> {
  @override
  Widget build(BuildContext context) {
    // TODO: Implement multi-step ID verification flow
    return const Placeholder();
  }
}
