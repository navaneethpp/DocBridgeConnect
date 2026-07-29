import 'dart:convert';
import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:flutter/foundation.dart';

abstract class QrValidationResult {
  const QrValidationResult();
}

class QrValidationSuccess extends QrValidationResult {
  const QrValidationSuccess(this.session);
  final PairingSession session;
}

class QrValidationFailure extends QrValidationResult {
  const QrValidationFailure(this.errorMessage);
  final String errorMessage;
}

class QrValidator {
  QrValidator._();

  static QrValidationResult validate(String rawData) {
    debugPrint('[PAIRING] Validating QR raw payload...');

    if (rawData.trim().isEmpty) {
      debugPrint('[PAIRING] Validation failed: QR Code data is empty');
      return const QrValidationFailure('QR Code data is empty.');
    }

    Map<String, dynamic> jsonMap;
    try {
      final decoded = jsonDecode(rawData);
      if (decoded is! Map<String, dynamic>) {
        debugPrint('[PAIRING] Validation failed: QR payload is not a JSON object');
        return const QrValidationFailure('Invalid QR Code format.');
      }
      jsonMap = decoded;
    } catch (e) {
      debugPrint('[PAIRING] Validation failed: JSON parse error: $e');
      return const QrValidationFailure('QR Code is not valid JSON data.');
    }

    final type = jsonMap['type'] as String?;
    if (type == null || type.isEmpty) {
      return const QrValidationFailure('Missing type in QR Code data.');
    }
    if (type != 'pairing') {
      return QrValidationFailure('Invalid QR Code type "$type". Expected "pairing".');
    }

    final version = (jsonMap['version'] as num?)?.toInt();
    if (version == null) {
      return const QrValidationFailure('Missing version in QR Code data.');
    }
    if (version < 1) {
      return QrValidationFailure('Unsupported QR Code version ($version).');
    }

    final host = jsonMap['host'] as String?;
    if (host == null || host.trim().isEmpty) {
      return const QrValidationFailure('Missing host IP in QR Code.');
    }

    final port = (jsonMap['port'] as num?)?.toInt();
    if (port == null || port <= 0) {
      return const QrValidationFailure('Missing or invalid port in QR Code.');
    }

    final sessionId = jsonMap['sessionId'] as String?;
    if (sessionId == null || sessionId.trim().isEmpty) {
      return const QrValidationFailure('Missing session ID in QR Code.');
    }

    final pairCode = jsonMap['pairCode'] as String?;
    if (pairCode == null || pairCode.trim().isEmpty) {
      return const QrValidationFailure('Missing pairing code in QR Code.');
    }

    final token = jsonMap['token'] as String?;
    if (token == null || token.trim().isEmpty) {
      return const QrValidationFailure('Missing security token in QR Code.');
    }

    final expiresAtRaw = jsonMap['expiresAt'];
    if (expiresAtRaw == null) {
      return const QrValidationFailure('Missing expiration timestamp in QR Code.');
    }

    try {
      final session = PairingSession.fromJson(jsonMap);
      if (session.isExpired) {
        debugPrint('[PAIRING] Validation failed: Session expired at ${session.expiresAt}');
        return const QrValidationFailure('Pairing QR Code has expired. Please refresh the web QR code.');
      }

      debugPrint('[PAIRING] Payload parsed successfully');
      debugPrint('[PAIRING] Host: ${session.host}');
      debugPrint('[PAIRING] Port: ${session.port}');
      debugPrint('[PAIRING] Session ID: ${session.sessionId}');

      return QrValidationSuccess(session);
    } catch (e) {
      debugPrint('[PAIRING] Validation failed: Parse exception: $e');
      return QrValidationFailure('Failed to parse pairing session: $e');
    }
  }
}
