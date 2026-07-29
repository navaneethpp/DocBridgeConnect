import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:docbridgeconnect/features/pairing/services/connection_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConnectionService Tests', () {
    test('Initial state is disconnected', () {
      final service = ConnectionService.instance;
      expect(service.state, equals(ServiceConnectionState.disconnected));
      expect(service.isConnected, isFalse);
      expect(service.activeSession, isNull);
    });

    test('connectAndAuthenticate returns false when host server is unreachable', () async {
      final service = ConnectionService.instance;
      final session = PairingSession(
        version: 1,
        type: 'pairing',
        host: '127.0.0.1',
        port: 59999, // Unreachable port
        sessionId: 'sess_test',
        pairCode: '123456',
        token: 'tok_test',
        expiresAt: DateTime.now().add(const Duration(minutes: 30)),
      );

      final success = await service.connectAndAuthenticate(session);
      expect(success, isFalse);
      expect(service.isConnected, isFalse);

      await service.disconnect();
      expect(service.state, equals(ServiceConnectionState.disconnected));
      expect(service.activeSession, isNull);
    });
  });
}
