import 'package:flutter/foundation.dart';

import '../config/constants.dart';

/// One entry in an admin-managed dropdown list.
@immutable
class ConfigOption {
  const ConfigOption({
    required this.value,
    required this.label,
    this.metadata = const {},
  });

  /// Machine value sent to the API (e.g. `music_jam`).
  final String value;

  /// What the user sees (e.g. `Music Jam`).
  final String label;

  /// List-specific extras: `mode` for categories, `metres` for visibility tiers.
  final Map<String, dynamic> metadata;

  factory ConfigOption.fromJson(Map<String, dynamic> j) => ConfigOption(
        value: j['value'] as String,
        label: (j['label'] as String?) ?? j['value'] as String,
        metadata: (j['metadata'] as Map?)?.cast<String, dynamic>() ?? const {},
      );

  Map<String, dynamic> toJson() => {
        'value': value,
        'label': label,
        'metadata': metadata,
      };
}

/// Server-driven app configuration, from `GET /api/config`.
///
/// Every getter takes a fallback from [AppConstants] so the app behaves exactly
/// as it did before this was introduced whenever config is missing — a first
/// launch with no network, or a server that predates migration 018.
@immutable
class AppConfig {
  const AppConfig({required this.settings, required this.lists});

  final Map<String, dynamic> settings;
  final Map<String, List<ConfigOption>> lists;

  /// The compiled-in defaults, used until the first successful fetch.
  static final AppConfig defaults = AppConfig(
    settings: const {},
    lists: {
      'interests': [
        for (final t in AppConstants.interestTags) ConfigOption(value: t, label: t),
      ],
    },
  );

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    final rawLists = (j['lists'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AppConfig(
      settings: (j['settings'] as Map?)?.cast<String, dynamic>() ?? const {},
      lists: {
        for (final entry in rawLists.entries)
          entry.key: [
            for (final o in (entry.value as List? ?? const []))
              ConfigOption.fromJson((o as Map).cast<String, dynamic>()),
          ],
      },
    );
  }

  Map<String, dynamic> toJson() => {
        'settings': settings,
        'lists': {
          for (final e in lists.entries) e.key: [for (final o in e.value) o.toJson()],
        },
      };

  // ---- typed reads --------------------------------------------------------

  int intOf(String key, int fallback) {
    final v = settings[key];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  double doubleOf(String key, double fallback) {
    final v = settings[key];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  bool boolOf(String key, bool fallback) {
    final v = settings[key];
    if (v is bool) return v;
    if (v == 'true') return true;
    if (v == 'false') return false;
    return fallback;
  }

  String stringOf(String key, String fallback) {
    final v = settings[key];
    return v is String ? v : fallback;
  }

  /// Options for a list, falling back to the compiled list for interests.
  List<ConfigOption> list(String key) {
    final found = lists[key];
    if (found != null && found.isNotEmpty) return found;
    return defaults.lists[key] ?? const [];
  }

  List<String> labels(String key) => [for (final o in list(key)) o.label];

  // ---- named settings used across the app ---------------------------------

  int get maxBioLength => intOf('max_bio_length', AppConstants.maxBioLength);
  int get minInterests => intOf('min_interests', AppConstants.minInterests);
  int get maxInterests => intOf('max_interests', 30);
  /// NOT admin-editable: the backend OTP generator emits 6 digits
  /// unconditionally, so a configurable length would lock users out.
  int get otpLength => AppConstants.otpLength;
  int get otpResendSeconds => intOf('otp_resend_seconds', AppConstants.otpResendSeconds);

  bool get eventsEnabled => boolOf('events_enabled', true);
  bool get gamesEnabled => boolOf('games_enabled', true);
  bool get discoverEnabled => boolOf('discover_enabled', true);
  bool get googleSignInEnabled => boolOf('google_signin_enabled', true);
  bool get maintenanceMode => boolOf('maintenance_mode', false);

  String get appDisplayName => stringOf('app_display_name', 'Gather');
  String get supportEmail => stringOf('support_email', '');
  String get termsUrl => stringOf('terms_url', '');
  String get privacyUrl => stringOf('privacy_url', '');
  String get announcementBanner => stringOf('announcement_banner', '');
  String get maintenanceMessage =>
      stringOf('maintenance_message', 'We are doing some upkeep. Back shortly.');
  String get offlineMessage => stringOf(
        'offline_message',
        'Check your internet connection and try again.',
      );

  List<ConfigOption> get interests => list('interests');
  List<ConfigOption> get eventCategories => list('event_categories');
  List<ConfigOption> get generations => list('generations');
  List<ConfigOption> get visibilityTiers => list('visibility_tiers');
}
