import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:flutter/foundation.dart';

enum ServiceConnectionState {
  disconnected,
  connecting,
  connected,
  failed,
}

class ConnectionService {
  ConnectionService._();

  static final ConnectionService instance = ConnectionService._();

  WebSocket? _webSocket;
  StreamSubscription? _socketSubscription;
  PairingSession? _activeSession;
  Timer? _authTimeoutTimer;

  ServiceConnectionState _state = ServiceConnectionState.disconnected;

  ServiceConnectionState get state => _state;
  PairingSession? get activeSession => _activeSession;
  bool get isConnected => _state == ServiceConnectionState.connected;

  Future<bool> connect(PairingSession session) => connectAndAuthenticate(session);

  /// Connects to the WebSocket pairing server at `ws://<host>:<port>` and authenticates the session.
  Future<bool> connectAndAuthenticate(
    PairingSession session, {
    void Function(String stage)? onStageChange,
  }) async {
    await disconnect();
    _activeSession = session;
    _state = ServiceConnectionState.connecting;

    final completer = Completer<bool>();

    try {
      final wsUrl = 'ws://${session.host}:${session.port}';
      debugPrint('[PAIRING] Opening WebSocket...');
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
        debugPrint('[PAIRING] WebSocket connected');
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
          disconnect();
        }
      });

      // 3. Listen to incoming WebSocket messages
      _socketSubscription = _webSocket!.listen(
        (data) {
          try {
            final text = data.toString();
            debugPrint('[PAIRING] Message received: $text');

            final json = jsonDecode(text);
            if (json is Map<String, dynamic>) {
              final type = json['type'] as String?;
              debugPrint('[PAIRING] Response: $type');

              if (type == 'connected') {
                debugPrint('[PAIRING] Pairing successful');
                _state = ServiceConnectionState.connected;
                _authTimeoutTimer?.cancel();
                onStageChange?.call('paired');
                if (!completer.isCompleted) {
                  completer.complete(true);
                }
              } else if (type == 'error') {
                final message = json['message'] ?? 'Authentication error';
                debugPrint('[PAIRING] Connection failed');
                debugPrint('[PAIRING] Reason: $message');
                _state = ServiceConnectionState.failed;
                _authTimeoutTimer?.cancel();
                onStageChange?.call('error');
                if (!completer.isCompleted) {
                  completer.complete(false);
                }
                disconnect();
              } else if (type == 'ping') {
                _webSocket?.add(jsonEncode({'type': 'pong'}));
              }
            }
          } catch (e, st) {
            debugPrint('[PAIRING] Error parsing message: $e');
            debugPrint('[PAIRING] Stack trace: $st');
          }
        },
        onError: (error, st) {
          debugPrint('[PAIRING] Connection failed');
          debugPrint('[PAIRING] Reason: $error');
          debugPrint('[PAIRING] Stack trace: $st');
          _state = ServiceConnectionState.failed;
          _authTimeoutTimer?.cancel();
          if (!completer.isCompleted) {
            completer.complete(false);
          }
          disconnect();
        },
        onDone: () {
          debugPrint('[PAIRING] WebSocket connection closed by server');
          if (_state != ServiceConnectionState.connected) {
            _state = ServiceConnectionState.disconnected;
          }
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
          'deviceName': 'Mobile Device',
          'platform': 'mobile',
        },
      });

      _webSocket!.add(authPayload);
      debugPrint('[PAIRING] Waiting for response');
      onStageChange?.call('waitingResponse');

    } catch (e, st) {
      debugPrint('[PAIRING] Connection failed');
      debugPrint('[PAIRING] Reason: $e');
      debugPrint('[PAIRING] Stack trace: $st');

      _state = ServiceConnectionState.failed;
      _authTimeoutTimer?.cancel();
      if (!completer.isCompleted) {
        completer.complete(false);
      }
      await disconnect();
    }

    return completer.future;
  }

  /// Closes WebSocket connection and cleans up subscriptions and timers.
  Future<void> disconnect() async {
    _authTimeoutTimer?.cancel();
    _authTimeoutTimer = null;

    await _socketSubscription?.cancel();
    _socketSubscription = null;

    if (_webSocket != null) {
      try {
        await _webSocket!.close(1000, 'Client disconnect');
      } catch (_) {}
      _webSocket = null;
    }

    _activeSession = null;
    _state = ServiceConnectionState.disconnected;
  }
}
