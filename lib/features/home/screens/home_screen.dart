import 'package:docbridgeconnect/core/theme/app_colors.dart';
import 'package:docbridgeconnect/core/theme/app_radius.dart';
import 'package:docbridgeconnect/core/theme/app_spacing.dart';
import 'package:docbridgeconnect/core/widgets/buttons/app_button.dart';
import 'package:docbridgeconnect/features/pairing/models/pairing_session.dart';
import 'package:docbridgeconnect/features/pairing/services/connection_service.dart';
import 'package:docbridgeconnect/features/pairing/widgets/security_badge.dart';
import 'package:docbridgeconnect/routes/route_names.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.session,
  });

  final PairingSession? session;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    ConnectionService.instance.addStateListener(_onConnectionStateChanged);
  }

  @override
  void dispose() {
    ConnectionService.instance.removeStateListener(_onConnectionStateChanged);
    super.dispose();
  }

  void _onConnectionStateChanged(ServiceConnectionState state) {
    if (state == ServiceConnectionState.disconnected || state == ServiceConnectionState.failed) {
      if (mounted) {
        debugPrint('[HomeScreen] Connection lost or closed — navigating back to pairing screen');
        context.go(RouteNames.pairing);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSession = widget.session ?? ConnectionService.instance.activeSession;
    final deviceName = activeSession?.deviceName ?? 'Desktop Workstation';
    final sessionId = activeSession?.sessionId ?? 'SESSION-849204';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('DocBridge Connect'),
        actions: [
          IconButton(
            icon: const Icon(Icons.power_settings_new_rounded, color: AppColors.error),
            onPressed: () async {
              await ConnectionService.instance.disconnect(reason: 'User disconnected via App Bar power icon');
              if (context.mounted) {
                context.go(RouteNames.pairing);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.md),

              // Connected Banner Card
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.card,
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.3),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.success.withValues(alpha: 0.08),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      color: AppColors.success,
                      size: 56,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Connected Successfully',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const SecurityBadge(
                      status: SecurityStatus.encrypted,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // Device & Session Details Card
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.card,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SESSION INFORMATION',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                    ),
                    const Divider(color: AppColors.border, height: AppSpacing.lg),
                    _DetailRow(
                      icon: Icons.desktop_windows_rounded,
                      label: 'Device Name',
                      value: deviceName,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _DetailRow(
                      icon: Icons.tag_rounded,
                      label: 'Session ID',
                      value: sessionId,
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Future Camera / Sync Placeholder Banner
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: AppRadius.card,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.center_focus_strong_rounded, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Document camera stream ready',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              AppButton(
                text: 'Disconnect Device',
                icon: Icons.link_off_rounded,
                enabled: true,
                onPressed: () async {
                  await ConnectionService.instance.disconnect(reason: 'User tapped Disconnect Device button');
                  if (context.mounted) {
                    context.go(RouteNames.pairing);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ],
    );
  }
}
