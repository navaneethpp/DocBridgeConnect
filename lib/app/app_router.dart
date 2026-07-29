import 'package:docbridgeconnect/features/home/screens/home_screen.dart';
import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:docbridgeconnect/features/pairing/screens/connecting_screen.dart';
import 'package:docbridgeconnect/features/pairing/screens/pairing_screen.dart';
import 'package:docbridgeconnect/features/splash/screens/splash_screen.dart';
import 'package:docbridgeconnect/routes/route_names.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  AppRouter._();

  static final router = GoRouter(
    initialLocation: RouteNames.splash,
    routes: [
      GoRoute(
        path: RouteNames.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.pairing,
        builder: (_, _) => const PairingScreen(),
      ),
      GoRoute(
        path: RouteNames.connecting,
        builder: (_, state) {
          final session = state.extra as PairingSession;
          return ConnectingScreen(session: session);
        },
      ),
      GoRoute(
        path: RouteNames.home,
        builder: (_, state) {
          final session = state.extra as PairingSession?;
          return HomeScreen(session: session);
        },
      ),
    ],
  );
}
