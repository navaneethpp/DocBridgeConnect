import 'package:flutter/services.dart';

class BatteryService {
  BatteryService._();

  static final BatteryService instance = BatteryService._();

  static const MethodChannel _channel = MethodChannel('plugins.flutter.io/battery');

  /// Fetches the current battery level (0-100).
  /// Returns a fallback value (e.g. 82) if the platform channel is unavailable or fails.
  Future<int> getBatteryLevel() async {
    try {
      final int? result = await _channel.invokeMethod<int>('getBatteryLevel');
      if (result != null && result >= 0 && result <= 100) {
        return result;
      }
    } catch (_) {
      // Fallback for emulators/simulators or unsupported platforms
    }
    return 82;
  }
}
