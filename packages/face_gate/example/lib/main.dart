import 'dart:io';

import 'package:face_gate/face_gate.dart';
import 'package:face_gate_coreml/face_gate_coreml.dart';
import 'package:face_gate_tflite/face_gate_tflite.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FaceGateExampleApp());
}

class FaceGateExampleApp extends StatelessWidget {
  const FaceGateExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FaceGate Example',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _showVerification = false;
  String _status = 'Tap the button to start age verification';

  AgeEstimationProvider _createProvider() {
    if (Platform.isIOS || Platform.isMacOS) {
      return CoreMLAgeProvider();
    }
    return TFLiteAgeProvider();
  }

  @override
  Widget build(BuildContext context) {
    if (_showVerification) {
      return Scaffold(
        body: AgeGateWidget(
          minimumAge: 18,
          provider: _createProvider(),
          auditLog: true,
          onVerified: (result) {
            setState(() {
              _showVerification = false;
              _status = 'Verified! Estimated age: ${result.estimatedAge}';
            });
          },
          onDenied: (result) {
            setState(() {
              _showVerification = false;
              _status =
                  'Denied. Estimated age: ${result.estimatedAge} (minimum: 18)';
            });
          },
          onError: (error) {
            setState(() {
              _showVerification = false;
              _status = 'Error: ${error.message}';
            });
          },
          onConsentDeclined: () {
            setState(() {
              _showVerification = false;
              _status = 'Consent declined';
            });
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('FaceGate Example')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.face, size: 80, color: Colors.blue),
              const SizedBox(height: 24),
              Text(
                _status,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () => setState(() => _showVerification = true),
                icon: const Icon(Icons.verified_user),
                label: const Text('Start Age Verification'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
