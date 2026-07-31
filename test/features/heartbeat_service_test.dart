import 'dart:convert';
import 'dart:io';
import 'package:docbridgeconnect/features/pairing/services/heartbeat_service.dart';
import 'package:flutter_test/flutter_test.dart';

class MockWebSocket implements WebSocket {
  final List<String> sentMessages = [];
  bool isClosed = false;

  @override
  int get readyState => isClosed ? WebSocket.closed : WebSocket.open;

  @override
  void add(dynamic data) {
    if (isClosed) {
      throw StateError('Cannot send on closed socket');
    }
    sentMessages.add(data.toString());
  }

  @override
  Future close([int? code, String? reason]) async {
    isClosed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('HeartbeatService Tests', () {
    late HeartbeatService heartbeatService;

    setUp(() {
      heartbeatService = HeartbeatService.instance;
      heartbeatService.start();
    });

    tearDown(() {
      heartbeatService.stop();
    });

    test('start and stop updates active and health state', () {
      expect(heartbeatService.isActive, true);
      expect(heartbeatService.isHealthy, true);

      heartbeatService.stop();
      expect(heartbeatService.isActive, false);
      expect(heartbeatService.isHealthy, false);
    });

    test('handlePing responds immediately with valid pong payload', () async {
      final mockSocket = MockWebSocket();
      bool errorTriggered = false;

      final pingPayload = {
        'type': 'ping',
        'timestamp': 1753945200,
      };

      await heartbeatService.handlePing(
        pingMessage: pingPayload,
        webSocket: mockSocket,
        deviceId: 'test_device_123',
        onError: () async {
          errorTriggered = true;
        },
      );

      expect(errorTriggered, false);
      expect(mockSocket.sentMessages.length, 1);

      final pongJson = jsonDecode(mockSocket.sentMessages.first) as Map<String, dynamic>;
      expect(pongJson['type'], 'pong');
      expect(pongJson['deviceId'], 'test_device_123');
      expect(pongJson['timestamp'], 1753945200);
      expect(pongJson['battery'], isNotNull);
      expect(pongJson['isConnected'], true);
    });

    test('handlePing calls onError when socket is null or closed', () async {
      bool errorTriggered = false;

      await heartbeatService.handlePing(
        pingMessage: {'type': 'ping'},
        webSocket: null,
        deviceId: 'test_device_123',
        onError: () async {
          errorTriggered = true;
        },
      );

      expect(errorTriggered, true);
    });

    test('sendDisconnectSignal transmits disconnect message', () async {
      final mockSocket = MockWebSocket();

      await heartbeatService.sendDisconnectSignal(mockSocket, sessionId: 'sess_999');

      expect(mockSocket.sentMessages.length, 1);
      final disconnectJson = jsonDecode(mockSocket.sentMessages.first) as Map<String, dynamic>;
      expect(disconnectJson['type'], 'disconnect');
      expect(disconnectJson['sessionId'], 'sess_999');
      expect(disconnectJson['reason'], 'app_detached');
    });
  });
}
