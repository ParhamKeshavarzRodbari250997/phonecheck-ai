import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme.dart';
import '../services/api_client.dart';

enum _AlignState { checking, misaligned, aligned }

class LiveCaptureScreen extends StatefulWidget {
  const LiveCaptureScreen({
    super.key,
    required this.api,
    required this.scanId,
    required this.step,
  });

  final ApiClient api;
  final String scanId;
  final Map<String, dynamic> step;

  @override
  State<LiveCaptureScreen> createState() => _LiveCaptureScreenState();
}

class _LiveCaptureScreenState extends State<LiveCaptureScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _initializing = true;
  String? _initError;
  bool _previewVisible = false;

  _AlignState _alignState = _AlignState.checking;
  String _statusMessage = 'Point the camera at the phone';
  int _alignedStreak = 0;
  bool _validating = false;
  bool _capturing = false;
  Timer? _validationTimer;

  static const _requiredAlignedFrames = 2;
  static const _validationInterval = Duration(milliseconds: 1500);
  static const _previewWarmup = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _validationTimer?.cancel();
    } else if (state == AppLifecycleState.resumed && !_initializing && !_capturing) {
      final c = _controller;
      if (c == null || !c.value.isInitialized) {
        _initCamera();
      } else if (_previewVisible) {
        _startValidationLoop(delay: _previewWarmup);
      }
    }
  }

  Future<void> _initCamera() async {
    _validationTimer?.cancel();
    setState(() {
      _initializing = true;
      _initError = null;
      _previewVisible = false;
    });

    final old = _controller;
    _controller = null;
    await old?.dispose();

    if (!mounted) return;

    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        setState(() {
          _initError = 'Camera permission is required. Enable it in Settings.';
          _initializing = false;
        });
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _initError = 'No camera found on this device.';
          _initializing = false;
        });
        return;
      }

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _initializing = false;
        _previewVisible = true;
        _alignState = _AlignState.checking;
        _statusMessage = 'Point the camera at the phone';
      });

      _startValidationLoop(delay: _previewWarmup);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initError = 'Camera failed to start: $e';
        _initializing = false;
      });
    }
  }

  void _startValidationLoop({Duration delay = Duration.zero}) {
    _validationTimer?.cancel();
    _validationTimer = Timer(delay, () {
      if (!mounted || _controller == null) return;
      _validateFrame();
      _validationTimer = Timer.periodic(_validationInterval, (_) => _validateFrame());
    });
  }

  Future<void> _validateFrame() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        !_previewVisible ||
        _validating ||
        _capturing) {
      return;
    }

    _validating = true;
    try {
      final file = await controller.takePicture();
      final result = await widget.api.validateFrame(
        scanId: widget.scanId,
        stepKey: widget.step['key'] as String,
        filePath: file.path,
      );
      try {
        await File(file.path).delete();
      } catch (_) {}

      if (!mounted) return;

      final ok = result['ok'] == true;
      final message = (result['message'] as String?) ?? _statusMessage;

      setState(() {
        _statusMessage = message;
        if (ok) {
          _alignedStreak++;
          _alignState = _alignedStreak >= _requiredAlignedFrames
              ? _AlignState.aligned
              : _AlignState.checking;
        } else {
          _alignedStreak = 0;
          _alignState = _AlignState.misaligned;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _alignedStreak = 0;
        _alignState = _AlignState.misaligned;
        _statusMessage = 'Could not verify position. Hold steady.';
      });
    } finally {
      _validating = false;
    }
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null || _alignState != _AlignState.aligned || _capturing) return;

    setState(() => _capturing = true);
    _validationTimer?.cancel();

    try {
      final picture = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(picture.path);
    } catch (e) {
      if (!mounted) return;
      setState(() => _capturing = false);
      _startValidationLoop(delay: _previewWarmup);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Capture failed: $e')),
      );
    }
  }

  Color get _borderColor {
    switch (_alignState) {
      case _AlignState.aligned:
        return AppColors.mint;
      case _AlignState.misaligned:
        return AppColors.damaged;
      case _AlignState.checking:
        return AppColors.used;
    }
  }

  IconData get _statusIcon {
    switch (_alignState) {
      case _AlignState.aligned:
        return Icons.check_circle_rounded;
      case _AlignState.misaligned:
        return Icons.cancel_rounded;
      case _AlignState.checking:
        return Icons.center_focus_strong_rounded;
    }
  }

  Widget _buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const ColoredBox(color: Colors.black);
    }

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.previewSize?.height ?? 1,
          height: controller.value.previewSize?.width ?? 1,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _validationTimer?.cancel();
    final controller = _controller;
    _controller = null;
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.step['title'] as String;
    final instruction = widget.step['instruction'] as String;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title, style: outfit(17, FontWeight.w600, color: Colors.white)),
      ),
      body: _initializing
          ? const Center(child: CircularProgressIndicator(color: AppColors.cyan))
          : _initError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_initError!, textAlign: TextAlign.center, style: dmSans(15, FontWeight.w500, color: Colors.white70)),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _initCamera,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildPreview(),
                          IgnorePointer(
                            child: Container(
                              margin: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: _borderColor, width: 4),
                                boxShadow: [
                                  BoxShadow(
                                    color: _borderColor.withValues(alpha: 0.35),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 28,
                            left: 20,
                            right: 20,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: _borderColor.withValues(alpha: 0.6)),
                              ),
                              child: Row(
                                children: [
                                  Icon(_statusIcon, color: _borderColor, size: 22),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          instruction,
                                          style: dmSans(13, FontWeight.w500, color: Colors.white),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _statusMessage,
                                          style: dmSans(12, FontWeight.w600, color: _borderColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GestureDetector(
                              onTap: _alignState == _AlignState.aligned && !_capturing ? _capturePhoto : null,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _alignState == _AlignState.aligned ? AppColors.mint : Colors.white38,
                                    width: 4,
                                  ),
                                  color: _alignState == _AlignState.aligned
                                      ? AppColors.mint.withValues(alpha: 0.25)
                                      : Colors.white12,
                                ),
                                child: _capturing
                                    ? const Padding(
                                        padding: EdgeInsets.all(22),
                                        child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.mint),
                                      )
                                    : Icon(
                                        Icons.camera_alt_rounded,
                                        size: 32,
                                        color: _alignState == _AlignState.aligned ? AppColors.mint : Colors.white38,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
