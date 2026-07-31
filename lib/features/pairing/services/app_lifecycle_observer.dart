import 'package:docbridgeconnect/features/pairing/services/connection_service.dart';
import 'package:flutter/widgets.dart';

class AppLifecycleObserver with WidgetsBindingObserver {
  AppLifecycleObserver._();

  static final AppLifecycleObserver instance = AppLifecycleObserver._();

  bool _isObserving = false;

  void initialize() {
    if (!_isObserving) {
      WidgetsBinding.instance.addObserver(this);
      _isObserving = true;
    }
  }

  void dispose() {
    if (_isObserving) {
      WidgetsBinding.instance.removeObserver(this);
      _isObserving = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('[AppLifecycle] App resumed');
        ConnectionService.instance.handleAppResumed();
        break;

      case AppLifecycleState.inactive:
        debugPrint('[AppLifecycle] App inactive — keeping WebSocket active');
        break;

      case AppLifecycleState.paused:
        debugPrint('[AppLifecycle] App paused — background mode');
        break;

      case AppLifecycleState.detached:
        debugPrint('[Heartbeat] App detached');
        ConnectionService.instance.handleAppDetached();
        break;

      case AppLifecycleState.hidden:
        debugPrint('[AppLifecycle] App hidden');
        break;
    }
  }
}
