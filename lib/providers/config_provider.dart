import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_config_model.dart';
import 'providers.dart';

/// Server-driven app configuration.
///
/// Resolved once at startup (see `app.dart`) and read synchronously thereafter
/// via [appConfig]. Kept as a FutureProvider so the startup gate can show the
/// offline screen while it is unresolved.
final appConfigProvider = FutureProvider<AppConfig>((ref) async {
  return ref.watch(configServiceProvider).load();
});

/// Synchronous read for widgets that must not care whether config has loaded.
///
/// Falls back to the cached copy, then to the compiled defaults, so a widget
/// never has to handle a loading state just to render a dropdown.
final appConfig = Provider<AppConfig>((ref) {
  final async = ref.watch(appConfigProvider);
  return async.valueOrNull ??
      ref.watch(configServiceProvider).cached() ??
      AppConfig.defaults;
});
