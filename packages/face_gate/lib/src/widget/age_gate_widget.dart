import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../face_gate.dart';

/// State of the age verification flow.
enum _VerificationState {
  consent,
  initializing,
  cameraReady,
  capturing,
  processing,
  verified,
  denied,
  error,
}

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

class _AgeGateWidgetState extends State<AgeGateWidget>
    with WidgetsBindingObserver {
  _VerificationState _state = _VerificationState.consent;
  CameraController? _cameraController;
  AuditLogger? _logger;
  int _attempts = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.auditLog) {
      _logger = AuditLogger();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeCamera();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      _disposeCamera();
      _logger?.log(AuditEventType.cameraStopped);
    } else if (state == AppLifecycleState.resumed) {
      if (_state == _VerificationState.cameraReady ||
          _state == _VerificationState.capturing) {
        _initializeCamera();
      }
    }
  }

  Future<void> _onConsentAccepted() async {
    _logger?.log(AuditEventType.consentGiven);
    setState(() => _state = _VerificationState.initializing);

    try {
      if (widget.provider != null) {
        await widget.provider!.initialize();
        _logger?.log(AuditEventType.providerInitialized,
            metadata: {'provider': widget.provider!.name});
      }
      await _initializeCamera();
    } on AgeGateError catch (e) {
      _handleError(e);
    } catch (e) {
      _handleError(ProviderInitError(e.toString()));
    }
  }

  void _onConsentDeclined() {
    _logger?.log(AuditEventType.consentDeclined);
    widget.onConsentDeclined?.call();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _handleError(const CameraError('No cameras available'));
        return;
      }

      // Prefer front camera
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      _logger?.log(AuditEventType.cameraStarted);

      if (mounted) {
        setState(() => _state = _VerificationState.cameraReady);
      }
    } catch (e) {
      _handleError(CameraError(e.toString()));
    }
  }

  Future<void> _capture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    setState(() => _state = _VerificationState.capturing);
    _logger?.log(AuditEventType.verificationStarted,
        metadata: {'attempt': _attempts + 1});

    try {
      final xFile = await _cameraController!.takePicture();
      final bytes = await File(xFile.path).readAsBytes();

      setState(() => _state = _VerificationState.processing);

      if (widget.provider == null) {
        _handleError(const ProviderInitError('No provider configured'));
        return;
      }

      final image = FaceImage.fromBytes(bytes);
      final result = await widget.provider!.estimateAge(image);
      _attempts++;

      // Build result with minimum age check applied
      final checkedResult = AgeEstimationResult(
        estimatedAge: result.estimatedAge,
        ageRange: result.ageRange,
        confidence: result.confidence,
        meetsMinimumAge: (result.estimatedAge ?? 0) >= widget.minimumAge,
        minimumAgeChecked: widget.minimumAge,
        liveness: result.liveness,
        timestamp: result.timestamp,
        providerName: result.providerName,
      );

      if (checkedResult.meetsMinimumAge) {
        _logger?.log(AuditEventType.verificationSuccess,
            metadata: {'age': checkedResult.estimatedAge});
        setState(() => _state = _VerificationState.verified);
        widget.onVerified(checkedResult);
      } else if (_attempts >= widget.maxAttempts) {
        _logger?.log(AuditEventType.verificationDenied,
            metadata: {'age': checkedResult.estimatedAge, 'final': true});
        setState(() => _state = _VerificationState.denied);
        widget.onDenied(checkedResult);
      } else {
        _logger?.log(AuditEventType.verificationDenied, metadata: {
          'age': checkedResult.estimatedAge,
          'attemptsRemaining': widget.maxAttempts - _attempts,
        });
        // Return to camera for retry
        setState(() => _state = _VerificationState.cameraReady);
      }
    } on AgeGateError catch (e) {
      _logger?.log(AuditEventType.verificationError, message: e.message);
      if (_attempts + 1 >= widget.maxAttempts) {
        _attempts++;
        _handleError(MaxAttemptsError(
          'Maximum attempts (${widget.maxAttempts}) exceeded',
        ));
      } else {
        _attempts++;
        setState(() {
          _state = _VerificationState.cameraReady;
          _errorMessage = e.message;
        });
      }
    } catch (e) {
      _logger?.log(AuditEventType.verificationError, message: e.toString());
      _handleError(ProviderInitError(e.toString()));
    }
  }

  void _handleError(AgeGateError error) {
    setState(() {
      _state = _VerificationState.error;
      _errorMessage = error.message;
    });
    widget.onError?.call(error);
  }

  void _disposeCamera() {
    _cameraController?.dispose();
    _cameraController = null;
  }

  @override
  Widget build(BuildContext context) {
    final ageGateTheme = widget.theme ?? AgeGateTheme.light();

    return ColoredBox(
      color: ageGateTheme.backgroundColor ?? Colors.black,
      child: switch (_state) {
        _VerificationState.consent => _buildConsentScreen(ageGateTheme),
        _VerificationState.initializing =>
          _buildLoadingScreen('Initializing...'),
        _VerificationState.cameraReady => _buildCameraScreen(ageGateTheme),
        _VerificationState.capturing =>
          _buildCameraScreen(ageGateTheme, capturing: true),
        _VerificationState.processing => _buildLoadingScreen('Analyzing...'),
        _VerificationState.verified =>
          _buildResultScreen('Verified', Icons.check_circle, Colors.green),
        _VerificationState.denied => _buildResultScreen(
            'Age requirement not met', Icons.cancel, Colors.red),
        _VerificationState.error => _buildErrorScreen(ageGateTheme),
      },
    );
  }

  Widget _buildConsentScreen(AgeGateTheme theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.face,
              size: 64,
              color: theme.primaryColor ?? Colors.blue,
            ),
            const SizedBox(height: 16),
            Text(
              'Age Verification',
              style: theme.textStyle?.copyWith(fontSize: 24) ??
                  const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
            ),
            const SizedBox(height: 16),
            Text(
              widget.consentText ?? ConsentDialog.defaultConsentText,
              textAlign: TextAlign.center,
              style: theme.textStyle ??
                  const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: _onConsentDeclined,
                  child: const Text('Decline'),
                ),
                const SizedBox(width: 16),
                FilledButton(
                  onPressed: _onConsentAccepted,
                  style: theme.buttonStyle,
                  child: const Text('I Agree'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingScreen(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraScreen(AgeGateTheme theme, {bool capturing = false}) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return _buildLoadingScreen('Starting camera...');
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(_cameraController!),
        CustomPaint(
          painter: FaceOverlayPainter(
            overlayColor: theme.overlayColor ?? const Color(0x99000000),
            guideColor: theme.faceGuideColor ?? Colors.green,
          ),
        ),
        if (_errorMessage != null)
          Positioned(
            top: 60,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withAlpha(200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Position your face in the oval',
                style: TextStyle(
                  color: Colors.white.withAlpha(200),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              if (_attempts > 0)
                Text(
                  'Attempt ${_attempts + 1} of ${widget.maxAttempts}',
                  style: TextStyle(
                    color: Colors.white.withAlpha(150),
                    fontSize: 12,
                  ),
                ),
              const SizedBox(height: 16),
              FloatingActionButton(
                onPressed: capturing ? null : _capture,
                backgroundColor: capturing ? Colors.grey : theme.primaryColor,
                child: capturing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.camera_alt, size: 32),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultScreen(String message, IconData icon, Color color) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 80, color: color),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorScreen(AgeGateTheme theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'An error occurred',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                _attempts = 0;
                _errorMessage = null;
                setState(() => _state = _VerificationState.consent);
              },
              style: theme.buttonStyle,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
