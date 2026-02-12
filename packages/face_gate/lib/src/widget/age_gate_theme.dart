import 'package:flutter/material.dart';

/// Theme configuration for [AgeGateWidget].
class AgeGateTheme {
  const AgeGateTheme({
    this.backgroundColor,
    this.primaryColor,
    this.textStyle,
    this.buttonStyle,
    this.overlayColor,
    this.faceGuideColor,
  });

  factory AgeGateTheme.light() => const AgeGateTheme(
        backgroundColor: Colors.white,
        primaryColor: Colors.blue,
        faceGuideColor: Colors.green,
      );

  factory AgeGateTheme.dark() => const AgeGateTheme(
        backgroundColor: Colors.black,
        primaryColor: Colors.blueAccent,
        faceGuideColor: Colors.greenAccent,
      );

  final Color? backgroundColor;
  final Color? primaryColor;
  final TextStyle? textStyle;
  final ButtonStyle? buttonStyle;
  final Color? overlayColor;
  final Color? faceGuideColor;
}
