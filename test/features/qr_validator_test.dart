import 'dart:convert';
import 'package:docbridgeconnect/features/pairing/services/qr_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QrValidator Tests', () {
    test('valid QR JSON with host and port parses into QrValidationSuccess', () {
      final validData = jsonEncode({
        'version': 1,
        'type': 'pairing',
        'host': '10.31.214.244',
        'port': 3001,
        'sessionId': 'sess_1234567890',
        'pairCode': '987654',
        'token': 'tok_sec_abc123',
        'expiresAt': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
        'deviceName': 'MacBook Pro',
      });

      final result = QrValidator.validate(validData);
      expect(result, isA<QrValidationSuccess>());

      final success = result as QrValidationSuccess;
      expect(success.session.host, equals('10.31.214.244'));
      expect(success.session.port, equals(3001));
      expect(success.session.sessionId, equals('sess_1234567890'));
      expect(success.session.pairCode, equals('987654'));
      expect(success.session.token, equals('tok_sec_abc123'));
      expect(success.session.deviceName, equals('MacBook Pro'));
      expect(success.session.isValid, isTrue);
      expect(success.session.isExpired, isFalse);
    });

    test('invalid JSON returns QrValidationFailure', () {
      final result = QrValidator.validate('not valid json');
      expect(result, isA<QrValidationFailure>());
      expect((result as QrValidationFailure).errorMessage, contains('JSON'));
    });

    test('wrong type returns QrValidationFailure', () {
      final invalidTypeData = jsonEncode({
        'version': 1,
        'type': 'invalid_type',
        'host': '10.31.214.244',
        'port': 3001,
        'sessionId': 'sess_123',
        'pairCode': '123456',
        'token': 'tok_123',
        'expiresAt': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
      });

      final result = QrValidator.validate(invalidTypeData);
      expect(result, isA<QrValidationFailure>());
      expect((result as QrValidationFailure).errorMessage, contains('Expected "pairing"'));
    });

    test('missing host returns QrValidationFailure', () {
      final missingHostData = jsonEncode({
        'version': 1,
        'type': 'pairing',
        'host': '',
        'port': 3001,
        'sessionId': 'sess_123',
        'pairCode': '123456',
        'token': 'tok_123',
        'expiresAt': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
      });

      final result = QrValidator.validate(missingHostData);
      expect(result, isA<QrValidationFailure>());
      expect((result as QrValidationFailure).errorMessage, contains('Missing host IP'));
    });

    test('missing required fields returns QrValidationFailure', () {
      final missingFieldData = jsonEncode({
        'version': 1,
        'type': 'pairing',
        'host': '10.31.214.244',
        'port': 3001,
        'sessionId': '',
        'pairCode': '123456',
        'token': 'tok_123',
        'expiresAt': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
      });

      final result = QrValidator.validate(missingFieldData);
      expect(result, isA<QrValidationFailure>());
      expect((result as QrValidationFailure).errorMessage, contains('Missing session ID'));
    });

    test('expired QR timestamp returns QrValidationFailure', () {
      final expiredData = jsonEncode({
        'version': 1,
        'type': 'pairing',
        'host': '10.31.214.244',
        'port': 3001,
        'sessionId': 'sess_123',
        'pairCode': '123456',
        'token': 'tok_123',
        'expiresAt': DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
      });

      final result = QrValidator.validate(expiredData);
      expect(result, isA<QrValidationFailure>());
      expect((result as QrValidationFailure).errorMessage, contains('expired'));
    });
  });
}
