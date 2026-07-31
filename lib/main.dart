import 'package:docbridgeconnect/app/app.dart';
import 'package:docbridgeconnect/features/pairing/services/app_lifecycle_observer.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppLifecycleObserver.instance.initialize();

  runApp(const DocBridgeConnect());
}
