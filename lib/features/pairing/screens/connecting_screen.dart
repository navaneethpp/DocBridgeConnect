import 'package:docbridgeconnect/core/theme/app_colors.dart';
import 'package:docbridgeconnect/core/theme/app_motion.dart';
import 'package:docbridgeconnect/core/theme/app_spacing.dart';
import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:docbridgeconnect/features/pairing/services/connection_service.dart';
import 'package:docbridgeconnect/features/pairing/widgets/connection_progress.dart';
import 'package:docbridgeconnect/features/pairing/widgets/security_badge.dart';
import 'package:docbridgeconnect/features/splash/widgets/animated_logo.dart';
import 'package:docbridgeconnect/routes/route_names.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ConnectingScreen extends StatefulWidget {
  const ConnectingScreen({
    super.key,
    required this.session,
  });

  final PairingSession session;

  @override
  State<ConnectingScreen> createState() => _ConnectingScreenState();
}

class _ConnectingScreenState extends State<ConnectingScreen> {
  @override
  void initState() {
    super.initState();
    _startConnectingProcess();
  }

  Future<void> _startConnectingProcess() async {
    final success = await ConnectionService.instance.connect(widget.session);

    if (!mounted) return;

    if (success) {
      context.go(RouteNames.home, extra: widget.session);
    } else {
      _showConnectionError();
    }
  }

  void _showConnectionError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.surface,
        content: Row(
          children: const [
            Icon(Icons.error_outline_rounded, color: AppColors.error),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Connection failed. Please try scanning again.',
                style: TextStyle(color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
    context.go(RouteNames.pairing);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xl),

              const AnimatedLogo(size: 100),

              const SizedBox(height: AppSpacing.xl),

              Text(
                'Connecting to Desktop...',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
              ),

              const SizedBox(height: AppSpacing.sm),

              AnimatedSwitcher(
                duration: AppMotion.normal,
                child: Text(
                  'Establishing a secure connection...',
                  key: const ValueKey('establishing_text'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ),

              const Expanded(
                child: Center(
                  child: ConnectionProgress(
                    size: 140,
                    strokeWidth: 4.5,
                  ),
                ),
              ),

              const SecurityBadge(
                status: SecurityStatus.connecting,
                isGlowing: true,
              ),

              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
