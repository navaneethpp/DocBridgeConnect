import 'package:docbridgeconnect/core/theme/app_radius.dart';
import 'package:docbridgeconnect/features/pairing/widgets/qr/qr_overlay.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScanner extends StatefulWidget {
  const QrScanner({
    super.key,
    required this.onDetected,
    this.isScanningEnabled = true,
  });

  final ValueChanged<String> onDetected;
  final bool isScanningEnabled;

  @override
  State<QrScanner> createState() => _QrScannerState();
}

class _QrScannerState extends State<QrScanner> with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  bool _isProcessing = false;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      returnImage: false,
      autoStart: false,
    );

    _startScannerSafely();
  }

  Future<void> _startScannerSafely() async {
    if (!mounted || _isInitializing || _controller.value.isRunning) {
      return;
    }

    _isInitializing = true;
    try {
      debugPrint('[PAIRING] Scanner starting...');
      await _controller.start();
      debugPrint('[PAIRING] Scanner started');
    } catch (e) {
      debugPrint('[PAIRING] Scanner start error: $e');
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> _stopScannerSafely() async {
    if (!_controller.value.isRunning) {
      return;
    }

    try {
      await _controller.stop();
      debugPrint('[PAIRING] Scanner stopped');
    } catch (e) {
      debugPrint('[PAIRING] Scanner stop error: $e');
    }
  }

  @override
  void didUpdateWidget(covariant QrScanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanningEnabled != oldWidget.isScanningEnabled) {
      if (widget.isScanningEnabled) {
        _isProcessing = false;
        _startScannerSafely();
      } else {
        _stopScannerSafely();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.isInitialized) return;

    switch (state) {
      case AppLifecycleState.resumed:
        if (widget.isScanningEnabled) {
          _startScannerSafely();
        }
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _stopScannerSafely();
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (!widget.isScanningEnabled || _isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null) return;

    final value = barcode.rawValue;
    if (value == null || value.trim().isEmpty) return;

    _isProcessing = true;
    widget.onDetected(value);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.card,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          const IgnorePointer(child: QrOverlay()),
        ],
      ),
    );
  }
}
