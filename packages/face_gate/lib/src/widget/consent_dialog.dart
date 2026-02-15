import 'package:flutter/material.dart';

import 'age_gate_theme.dart';

/// GDPR/CCPA consent dialog shown before face verification.
class ConsentDialog extends StatelessWidget {
  const ConsentDialog({
    super.key,
    required this.consentText,
    required this.onAccepted,
    required this.onDeclined,
    this.theme,
  });

  final String consentText;
  final VoidCallback onAccepted;
  final VoidCallback onDeclined;
  final AgeGateTheme? theme;

  /// Default consent text for face age verification.
  static const defaultConsentText =
      'This app uses facial analysis to estimate your age for age verification '
      'purposes. Your face image will be processed on-device and will not be '
      'stored or transmitted. By proceeding, you consent to this processing.';

  /// Show the consent dialog and return whether the user accepted.
  static Future<bool> show(
    BuildContext context, {
    String? consentText,
    AgeGateTheme? theme,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ConsentDialog(
        consentText: consentText ?? defaultConsentText,
        onAccepted: () => Navigator.of(context).pop(true),
        onDeclined: () => Navigator.of(context).pop(false),
        theme: theme,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final primaryColor = theme?.primaryColor ?? colorScheme.primary;

    return AlertDialog(
      icon: Icon(Icons.face, size: 48, color: primaryColor),
      title: const Text('Age Verification'),
      content: SingleChildScrollView(
        child: Text(
          consentText,
          style: theme?.textStyle ?? Theme.of(context).textTheme.bodyMedium,
        ),
      ),
      actions: [
        TextButton(
          onPressed: onDeclined,
          child: const Text('Decline'),
        ),
        FilledButton(
          onPressed: onAccepted,
          style: theme?.buttonStyle,
          child: const Text('I Agree'),
        ),
      ],
    );
  }
}
