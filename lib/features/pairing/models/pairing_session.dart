class PairingSession {
  const PairingSession({
    required this.version,
    required this.type,
    required this.host,
    required this.port,
    required this.sessionId,
    required this.pairCode,
    required this.token,
    required this.expiresAt,
    this.deviceName,
  });

  final int version;
  final String type;
  final String host;
  final int port;
  final String sessionId;
  final String pairCode;
  final String token;
  final DateTime expiresAt;
  final String? deviceName;

  factory PairingSession.fromJson(Map<String, dynamic> json) {
    final expiresAtRaw = json['expiresAt'];
    DateTime expiresAtDate;
    if (expiresAtRaw is String) {
      expiresAtDate = DateTime.tryParse(expiresAtRaw) ?? DateTime.now();
    } else if (expiresAtRaw is int) {
      expiresAtDate = DateTime.fromMillisecondsSinceEpoch(expiresAtRaw);
    } else {
      expiresAtDate = DateTime.now();
    }

    return PairingSession(
      version: (json['version'] as num?)?.toInt() ?? 1,
      type: json['type'] as String? ?? '',
      host: json['host'] as String? ?? '',
      port: (json['port'] as num?)?.toInt() ?? 3001,
      sessionId: json['sessionId'] as String? ?? '',
      pairCode: json['pairCode'] as String? ?? '',
      token: json['token'] as String? ?? '',
      expiresAt: expiresAtDate,
      deviceName: json['deviceName'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'type': type,
      'host': host,
      'port': port,
      'sessionId': sessionId,
      'pairCode': pairCode,
      'token': token,
      'expiresAt': expiresAt.toIso8601String(),
      if (deviceName != null) 'deviceName': deviceName,
    };
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  bool get isValid =>
      type == 'pairing' &&
      version >= 1 &&
      host.isNotEmpty &&
      port > 0 &&
      sessionId.isNotEmpty &&
      pairCode.isNotEmpty &&
      token.isNotEmpty &&
      !isExpired;
}
