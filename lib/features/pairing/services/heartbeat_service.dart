import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:docbridgeconnect/core/services/battery_service.dart';
import 'package:flutter/foundation.dart';

class HeartbeatService {
  HeartbeatService._();

  static final HeartbeatService instance = HeartbeatService._();

  DateTime? _lastHeartbeat;
  bool _isActive = false;

  DateTime? get lastHeartbeat => _lastHeartbeat;
  bool get isActive => _isActive;

  /// Connection health is true if a heartbeat was processed within the last 30 seconds
  bool get isHealthy {
    if (!_isActive || _lastHeartbeat == null) {
      return false;
    }
    final healthy = DateTime.now().difference(_lastHeartbeat!) < const Duration(seconds: 30);
    if (healthy) {
      debugPrint('[Heartbeat] Connection healthy');
    }
    return healthy;
  }

  void start() {
    _isActive = true;
    _lastHeartbeat = DateTime.now();
    debugPrint('[Heartbeat] Heartbeat service started');
    debugPrint('[Heartbeat] Connection healthy');
  }

  /// Handles incoming PING message and immediately transmits PONG response.
  Future<void> handlePing({
    required Map<String, dynamic> pingMessage,
    required WebSocket? webSocket,
    required String deviceId,
    required Future<void> Function() onError,
  }) async {
    debugPrint('[Heartbeat] PING received');

    if (webSocket == null || webSocket.readyState != WebSocket.open) {
      debugPrint('[Heartbeat] WebSocket closed');
      await onError();
      return;
    }

    try {
      final timestamp = pingMessage['timestamp'] ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
      final batteryLevel = await BatteryService.instance.getBatteryLevel();

      final pongPayload = jsonEncode({
        'type': 'pong',
        'deviceId': deviceId,
        'timestamp': timestamp,
        'battery': batteryLevel,
        'isConnected': true,
      });

      webSocket.add(pongPayload);
      debugPrint('[Heartbeat] PONG sent');

      _lastHeartbeat = DateTime.now();
      debugPrint('[Heartbeat] Last heartbeat updated');
      debugPrint('[Heartbeat] Connection healthy');
    } catch (e) {
      debugPrint('[Heartbeat] Failed to send PONG: $e');
      debugPrint('[Heartbeat] WebSocket closed');
      await onError();
    }
  }

  /// Sends explicit disconnect payload to the server before closing socket.
  Future<void> sendDisconnectSignal(WebSocket? webSocket, {String? sessionId}) async {
    debugPrint('[Heartbeat] App detached');
    debugPrint('[Heartbeat] Sending disconnect');

    if (webSocket != null && webSocket.readyState == WebSocket.open) {
      try {
        final payload = jsonEncode({
          'type': 'disconnect',
          'sessionId': sessionId ?? '',
          'reason': 'app_detached',
        });
        webSocket.add(payload);
      } catch (e) {
        debugPrint('[Heartbeat] Error sending disconnect message: $e');
      }
    }
  }

  void stop() {
    _isActive = false;
    _lastHeartbeat = null;
    debugPrint('[Heartbeat] WebSocket closed');
    debugPrint('[Heartbeat] Heartbeat stopped');
    debugPrint('[Heartbeat] Socket closed');
  }
}
