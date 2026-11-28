import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:docbridgeconnect/features/pairing/services/heartbeat_service.dart';
import 'package:flutter/foundation.dart';

enum ServiceConnectionState {
  idle,
  scanning,
  connecting,
  authenticating,
  connected,
  reconnecting,
  disconnected,
  failed,
}

typedef ConnectionManager = ConnectionService;

class ConnectionService {
  ConnectionService._();

  static final ConnectionService instance = ConnectionService._();

  WebSocket? _webSocket;
  StreamSubscription? _socketSubscription;
  PairingSession? _activeSession;
  Timer? _authTimeoutTimer;
  bool _isReconnecting = false;

  ServiceConnectionState _state = ServiceConnectionState.disconnected;

  final List<void Function(ServiceConnectionState state)> _stateListeners = [];

  ServiceConnectionState get state => _state;
  PairingSession? get activeSession => _activeSession;
  bool get isConnected => _state == ServiceConnectionState.connected;
  bool get isReconnecting => _isReconnecting;

  void addStateListener(void Function(ServiceConnectionState state) listener) {
    if (!_stateListeners.contains(listener)) {
      _stateListeners.add(listener);
    }
  }

  void removeStateListener(void Function(ServiceConnectionState state) listener) {
    _stateListeners.remove(listener);
  }

  void _notifyStateChange(ServiceConnectionState newState) {
    _state = newState;
    for (final listener in List.from(_stateListeners)) {
      try {
        listener(newState);
      } catch (e) {
        debugPrint('[PAIRING] Error in state listener: $e');
      }
    }
  }

  Future<bool> connect(PairingSession session) => connectAndAuthenticate(session);

  /// Connects to the WebSocket pairing server at `ws://<host>:<port>` and authenticates the session.
  Future<bool> connectAndAuthenticate(
    PairingSession session, {
    void Function(String stage)? onStageChange,
  }) async {
    // Guard against tearing down an active, healthy socket to the same session
    if (_state == ServiceConnectionState.connected &&
        _activeSession?.sessionId == session.sessionId &&
        _webSocket != null &&
        _webSocket!.readyState == WebSocket.open) {
      debugPrint('[Socket] Already connected to session ${session.sessionId}. Reusing active WebSocket.');
      onStageChange?.call('paired');
      return true;
    }

    final isReplacingSocket = _webSocket != null || _state == ServiceConnectionState.connected;
    if (isReplacingSocket) {
      _isReconnecting = true;
      _notifyStateChange(ServiceConnectionState.reconnecting);
      onStageChange?.call('reconnecting');
      debugPrint('[Socket] Replacing active WebSocket connection. Transitioning state to Reconnecting.');
    } else {
      _notifyStateChange(ServiceConnectionState.connecting);
      onStageChange?.call('connecting');
    }

    // Perform quiet teardown of previous socket if replacing
    await _quietClosePreviousSocket(reason: 'Replacing socket for reconnect', initiatedBy: 'Local');

    _activeSession = session;
    final completer = Completer<bool>();

    try {
      final wsUrl = 'ws://${session.host}:${session.port}';
      debugPrint('[Socket] Creating WebSocket');
      debugPrint('[Socket] Connecting...');
      debugPrint('[PAIRING] URL: $wsUrl');
      onStageChange?.call('connecting');

      // 1. Connect to WebSocket server with 6-second timeout
      _webSocket = await WebSocket.connect(wsUrl).timeout(
        const Duration(seconds: 6),
        onTimeout: () {
          throw TimeoutException('WebSocket connection attempt timed out.');
        },
      );

      if (_webSocket?.readyState == WebSocket.open) {
        debugPrint('[Socket] Connected');
        _notifyStateChange(ServiceConnectionState.authenticating);
        onStageChange?.call('socketConnected');
      } else {
        throw Exception('WebSocket failed to reach OPEN state.');
      }

      // 2. Set response timeout handler (6 seconds)
      _authTimeoutTimer = Timer(const Duration(seconds: 6), () {
        if (!completer.isCompleted) {
          debugPrint('[PAIRING] Connection failed');
          debugPrint('[PAIRING] Reason: Authentication response timed out.');
          onStageChange?.call('authTimeout');
          completer.complete(false);
          disconnect(reason: 'Authentication timeout', initiatedBy: 'Local');
        }
      });

      // 3. Listen to incoming WebSocket messages
      _socketSubscription = _webSocket!.listen(
        (data) {
          try {
            final text = data.toString();
            final json = jsonDecode(text);

            if (json is Map<String, dynamic>) {
              final type = json['type'] as String?;
              debugPrint('[Socket] Message received: ${type ?? "unknown"}');

              if (type == 'connected') {
                debugPrint('[Socket] Registration successful');
                debugPrint('[Socket] Waiting for messages');
                _isReconnecting = false;
                _notifyStateChange(ServiceConnectionState.connected);
                _authTimeoutTimer?.cancel();
                HeartbeatService.instance.start();
                onStageChange?.call('paired');
                if (!completer.isCompleted) {
                  completer.complete(true);
                }
              } else if (type == 'error') {
                final message = json['message'] ?? 'Authentication error';
                debugPrint('[PAIRING] Connection failed');
                debugPrint('[PAIRING] Reason: $message');
                _isReconnecting = false;
                _authTimeoutTimer?.cancel();
                onStageChange?.call('error');
                if (!completer.isCompleted) {
                  completer.complete(false);
                }
                disconnect(failedState: true, reason: 'Authentication error: $message', initiatedBy: 'Remote');
              } else if (type == 'ping') {
                debugPrint('[Socket] Message received: ping');
                HeartbeatService.instance.handlePing(
                  pingMessage: json,
                  webSocket: _webSocket,
                  deviceId: _activeSession?.sessionId ?? 'mobile_companion',
                  onError: () async {
                    await disconnect(failedState: true, reason: 'Failed sending PONG', initiatedBy: 'Local');
                  },
                );
                debugPrint('[Socket] Pong sent');
              } else if (type == 'disconnect') {
                debugPrint('[Socket] Disconnect command received from server');
                disconnect(reason: 'Disconnect requested by desktop website', initiatedBy: 'Remote');
              }
            }
          } catch (e, st) {
            debugPrint('[Socket] Error parsing message: $e');
            debugPrint('[Socket] Stack Trace: $st');
          }
        },
        onError: (error, st) {
          debugPrint('[Socket] Error received');
          debugPrint('Exception: $error');
          debugPrint('Stack Trace: $st');
          _authTimeoutTimer?.cancel();
          _isReconnecting = false;
          if (!completer.isCompleted) {
            completer.complete(false);
          }
          disconnect(failedState: true, reason: 'Socket error: $error', initiatedBy: 'Remote');
        },
        onDone: () {
          if (_isReconnecting) {
            debugPrint('[Socket] Previous socket closed during reconnection handshake');
            return;
          }
          debugPrint('[Socket] Close event received');
          debugPrint('Close Code: ${_webSocket?.closeCode ?? 1000}');
          debugPrint('Reason: ${_webSocket?.closeReason ?? "Normal Closure"}');
          debugPrint('Initiated By: Remote');
          debugPrint('Stack Trace: ${StackTrace.current}');
          disconnect(reason: 'Socket closed by server', initiatedBy: 'Remote');
        },
      );

      // 4. Send authentication payload
      debugPrint('[PAIRING] Sending authentication');
      onStageChange?.call('authenticating');

      final authPayload = jsonEncode({
        'type': 'authenticate',
        'sessionId': session.sessionId,
        'token': session.token,
        'pairCode': session.pairCode,
        'deviceInfo': {
          'deviceName': session.deviceName ?? 'Mobile Device',
          'platform': 'mobile',
        },
      });

      _webSocket!.add(authPayload);
      debugPrint('[PAIRING] Waiting for response');
      onStageChange?.call('waitingResponse');
    } catch (e, st) {
      debugPrint('[Socket] Error received');
      debugPrint('Exception: $e');
      debugPrint('Stack Trace: $st');

      _isReconnecting = false;
      _authTimeoutTimer?.cancel();
      if (!completer.isCompleted) {
        completer.complete(false);
      }
      await disconnect(failedState: true, reason: 'Connection exception: $e', initiatedBy: 'Local');
    }

    return completer.future;
  }

  /// Triggered on App Lifecycle Resumed
  Future<void> handleAppResumed() async {
    if (_activeSession != null && (_webSocket == null || _webSocket!.readyState != WebSocket.open)) {
      debugPrint('[PAIRING] Reconnecting session after app resume...');
      await connectAndAuthenticate(_activeSession!);
    }
  }

  /// Triggered on App Lifecycle Detached (Terminating)
  Future<void> handleAppDetached() async {
    debugPrint('[Heartbeat] App detached');
    debugPrint('[Heartbeat] Sending disconnect');
    await HeartbeatService.instance.sendDisconnectSignal(_webSocket, sessionId: _activeSession?.sessionId);
    await disconnect(reason: 'App detached', initiatedBy: 'Local');
  }

  /// Safely closes the previous socket without triggering UI state disconnection during a reconnect.
  Future<void> _quietClosePreviousSocket({
    required String reason,
    required String initiatedBy,
  }) async {
    HeartbeatService.instance.stop();

    _authTimeoutTimer?.cancel();
    _authTimeoutTimer = null;

    await _socketSubscription?.cancel();
    _socketSubscription = null;

    if (_webSocket != null) {
      final code = _webSocket?.closeCode ?? 1000;
      debugPrint('[Socket] Reconnection quiet socket close');
      debugPrint('Close Code: $code');
      debugPrint('Reason: $reason');
      debugPrint('Initiated By: $initiatedBy');
      try {
        await _webSocket!.close(1000, reason);
      } catch (_) {}
      _webSocket = null;
    }
  }

  /// Closes WebSocket connection and cleans up subscriptions and timers.
  Future<void> disconnect({
    bool failedState = false,
    String reason = 'Normal Closure',
    String initiatedBy = 'Local',
  }) async {
    _isReconnecting = false;

    if (_webSocket != null || _socketSubscription != null) {
      final code = _webSocket?.closeCode ?? 1000;
      debugPrint('[Socket] Close event received');
      debugPrint('Close Code: $code');
      debugPrint('Reason: $reason');
      debugPrint('Initiated By: $initiatedBy');
      debugPrint('Stack Trace: ${StackTrace.current}');
    }

    await _quietClosePreviousSocket(reason: reason, initiatedBy: initiatedBy);

    _activeSession = null;
    _notifyStateChange(failedState ? ServiceConnectionState.failed : ServiceConnectionState.disconnected);
  }
}
