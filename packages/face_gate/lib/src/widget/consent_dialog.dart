import 'package:flutter/material.dart';

/// GDPR/CCPA consent dialog shown before face verification.
class ConsentDialog extends StatelessWidget {
  const ConsentDialog({
    super.key,
    required this.consentText,
    required this.onAccepted,
    required this.onDeclined,
  });

  final String consentText;
  final VoidCallback onAccepted;
  final VoidCallback onDeclined;

  @override
  Widget build(BuildContext context) {
    // TODO: Implement consent dialog UI
    return const Placeholder();
  }
}
