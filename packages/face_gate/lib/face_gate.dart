/// Drop-in face age verification for Flutter.
///
/// Supports face-only age estimation and optional ID document + face
/// verification. Provider-agnostic: swap between on-device and cloud
/// models with a single line.
library;

// Core
export 'src/core/age_estimation_provider.dart';
export 'src/core/age_estimation_result.dart';
export 'src/core/provider_capabilities.dart';
export 'src/core/face_image.dart';
export 'src/core/liveness_result.dart';
export 'src/core/age_gate_error.dart';
export 'src/core/id_verification_provider.dart';
export 'src/core/document_scan_result.dart';
export 'src/core/face_match_result.dart';
export 'src/core/id_verification_result.dart';

// Widget
export 'src/widget/age_gate_widget.dart';
export 'src/widget/age_gate_theme.dart';
export 'src/widget/consent_dialog.dart';
export 'src/widget/face_overlay_painter.dart';
export 'src/widget/id_verification_flow.dart';

// API
export 'src/api/face_gate_api.dart';

// Utils
export 'src/utils/audit_logger.dart';
export 'src/utils/image_utils.dart';
