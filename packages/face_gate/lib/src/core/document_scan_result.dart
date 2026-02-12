import 'package:face_gate/face_gate.dart';

/// Result of scanning an ID document.
class DocumentScanResult {
  const DocumentScanResult({
    required this.isValid,
    this.fullName,
    this.dateOfBirth,
    this.ageFromDOB,
    this.expiryDate,
    this.isExpired = false,
    this.documentNumber,
    this.nationality,
    this.detectedType,
    this.documentPhoto,
    this.tamperConfidence = 1.0,
    this.rawFields = const {},
  });

  final bool isValid;
  final String? fullName;
  final DateTime? dateOfBirth;
  final int? ageFromDOB;
  final DateTime? expiryDate;
  final bool isExpired;
  final String? documentNumber;
  final String? nationality;
  final DocumentType? detectedType;
  final FaceImage? documentPhoto;
  final double tamperConfidence;
  final Map<String, String> rawFields;
}
