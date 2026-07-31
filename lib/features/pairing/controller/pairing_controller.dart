import 'dart:async';
import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:docbridgeconnect/features/pairing/models/pairing_state.dart';
import 'package:docbridgeconnect/features/pairing/models/pairing_status.dart';
import 'package:docbridgeconnect/features/pairing/services/connection_service.dart';
import 'package:docbridgeconnect/features/pairing/services/pair_code_validator.dart';
import 'package:docbridgeconnect/features/pairing/services/qr_validator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PairingController extends ChangeNotifier {
  PairingController({
    PairingState initialState = PairingState.scanning,
    this.onError,
    this.onPairedSuccess,
  }) : _state = initialState {
    ConnectionService.instance.addStateListener(_onConnectionStateChanged);
  }

  PairingState _state;
  PairingSession? _activeSession;
  String? _errorMessage;

  final ValueChanged<String>? onError;
  final VoidCallback? onPairedSuccess;

  PairingState get state => _state;
  PairingSession? get activeSession => _activeSession;
  String? get errorMessage => _errorMessage;

  void _onConnectionStateChanged(ServiceConnectionState connectionState) {
    switch (connectionState) {
      case ServiceConnectionState.reconnecting:
        _setState(PairingState.reconnecting);
        break;
      case ServiceConnectionState.connecting:
        _setState(PairingState.connecting);
        break;
      case ServiceConnectionState.authenticating:
        _setState(PairingState.authenticating);
        break;
      case ServiceConnectionState.connected:
        if (_state != PairingState.paired) {
          _setState(PairingState.paired);
        }
        break;
      case ServiceConnectionState.disconnected:
      case ServiceConnectionState.failed:
        if (_state == PairingState.paired || _state == PairingState.connecting) {
          debugPrint('[PAIRING] Connection state changed to $connectionState — setting UI state to failed/disconnected');
          setFailed('Connection closed');
        }
        break;
      case ServiceConnectionState.idle:
      case ServiceConnectionState.scanning:
        _setState(PairingState.scanning);
        break;
    }
  }

  /// Map internal PairingState to WaitingStatus widget's PairingStatus model
  PairingStatus get status {
    switch (_state) {
      case PairingState.idle:
      case PairingState.scanning:
        return PairingStatus.idle;
      case PairingState.qrDetected:
      case PairingState.validating:
        return PairingStatus.searching;
      case PairingState.connecting:
      case PairingState.socketConnected:
      case PairingState.authenticating:
      case PairingState.waitingResponse:
        return PairingStatus.connecting;
      case PairingState.reconnecting:
        return PairingStatus.reconnecting;
      case PairingState.paired:
        return PairingStatus.connected;
      case PairingState.disconnected:
      case PairingState.failed:
        return PairingStatus.failed;
    }
  }

  PairingStatusConfig get statusConfig => status.config;

  /// Handles incoming raw QR data from scanner
  Future<void> handleQrScan(String rawData) async {
    if (_state.isProcessing || _state == PairingState.paired) {
      return;
    }

    _setState(PairingState.qrDetected);
    debugPrint('[PAIRING] QR detected');

    _setState(PairingState.validating);
    final result = QrValidator.validate(rawData);

    if (result is QrValidationFailure) {
      setFailed(result.errorMessage);
      return;
    }

    if (result is QrValidationSuccess) {
      _activeSession = result.session;
      await _executeConnection(result.session);
    }
  }

  /// Alias for pair code processing
  void startPairCodeProcess(String code) => handlePairCode(code);

  /// Handles manual pair code input
  Future<void> handlePairCode(String code) async {
    if (_state.isProcessing || _state == PairingState.paired) {
      return;
    }

    final validationError = PairCodeValidator.getValidationError(code);
    if (validationError != null) {
      setFailed(validationError);
      return;
    }

    setFailed('Pairing with code requires an active desktop session. Please scan the QR code.');
  }

  Future<void> _executeConnection(PairingSession session) async {
    _setState(PairingState.connecting);

    final success = await ConnectionService.instance.connectAndAuthenticate(
      session,
      onStageChange: (stage) {
        switch (stage) {
          case 'reconnecting':
            _setState(PairingState.reconnecting);
            break;
          case 'connecting':
            _setState(PairingState.connecting);
            break;
          case 'socketConnected':
            _setState(PairingState.socketConnected);
            break;
          case 'authenticating':
            _setState(PairingState.authenticating);
            break;
          case 'waitingResponse':
            _setState(PairingState.waitingResponse);
            break;
          case 'paired':
            _setState(PairingState.paired);
            break;
          case 'error':
          case 'authTimeout':
            _setState(PairingState.failed);
            break;
        }
      },
    );

    if (success) {
      _setState(PairingState.paired);
      HapticFeedback.lightImpact();
      onPairedSuccess?.call();
    } else {
      setFailed('Failed to establish a secure connection with the desktop.');
    }
  }

  void setFailed(String message) {
    _errorMessage = message;
    _setState(PairingState.failed);
    HapticFeedback.heavyImpact();
    onError?.call(message);
  }

  /// Alias for restarting scanner/resetting to scanning
  void resetToIdle() => resetToScanning();
  void retry() => resetToScanning();

  /// Resets state back to scanning allowing the user to scan again
  Future<void> resetToScanning() async {
    await ConnectionService.instance.disconnect();
    _errorMessage = null;
    _activeSession = null;
    _setState(PairingState.scanning);
    debugPrint('[PAIRING] Scanner restarted');
  }

  void _setState(PairingState newState) {
    if (_state != newState) {
      _state = newState;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    ConnectionService.instance.removeStateListener(_onConnectionStateChanged);
    super.dispose();
  }
}
