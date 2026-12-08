import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/routes.dart';
import 'config/theme.dart';
import 'providers/config_provider.dart';
import 'widgets/common/offline_view.dart';

class HlopplApp extends ConsumerWidget {
  const HlopplApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'hloppl',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      // Wraps every route, so the offline gate and the maintenance screen apply
      // app-wide without each screen opting in.
      builder: (context, child) => _StartupGate(child: child),
    );
  }
}

/// Resolves server config before the app is usable.
///
/// Three outcomes:
///  - config loaded (from network OR cache) → render the app
///  - no config and no cache → offline screen with retry
///  - maintenance_mode on → maintenance screen
///
/// Only a genuine first-launch-with-no-network reaches the offline screen:
/// ConfigService.load() falls back to its cached copy, which has no TTL.
class _StartupGate extends ConsumerWidget {
  const _StartupGate({required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(appConfigProvider);

    return async.when(
      // A cached config resolves synchronously enough that this is brief; it is
      // only a real wait on first launch.
      loading: () => const _Splash(),
      error: (_, __) => OfflineScreen(
        // No config means no admin-provided copy either, so OfflineView's own
        // default wording is used.
        onRetry: () async {
          ref.invalidate(appConfigProvider);
          await ref.read(appConfigProvider.future);
        },
      ),
      data: (config) {
        if (config.maintenanceMode) {
          return _Maintenance(
            message: config.maintenanceMessage,
            onRetry: () async {
              ref.invalidate(appConfigProvider);
              await ref.read(appConfigProvider.future);
            },
          );
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class _Maintenance extends StatelessWidget {
  const _Maintenance({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: OfflineView(
          title: 'Back soon',
          message: message,
          onRetry: onRetry,
        ),
      ),
    );
  }
}
