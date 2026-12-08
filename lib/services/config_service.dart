import '../models/app_config_model.dart';
import 'api_service.dart';
import 'local_cache_service.dart';

/// Fetches server-driven app configuration.
///
/// The last good config is cached with **no TTL** on purpose: it is the only
/// thing that lets the app render real interests and categories on a cold
/// launch with no network. Stale config is far better than an empty dropdown.
class ConfigService {
  ConfigService(this._api);

  final ApiService _api;

  static const _cacheKey = 'app_config_v1';

  /// Loads from the API, caching on success.
  Future<AppConfig> fetch() async {
    final json = await _api.get<Map<String, dynamic>>('/config');
    final config = AppConfig.fromJson(json);
    await LocalCacheService.instance.put(_cacheKey, config.toJson());
    return config;
  }

  /// The last successfully fetched config, or null if there has never been one.
  AppConfig? cached() {
    final raw = LocalCacheService.instance.get<Object>(_cacheKey);
    if (raw is Map) {
      return AppConfig.fromJson(raw.cast<String, dynamic>());
    }
    return null;
  }

  /// Network first, falling back to cache. Rethrows only when there is no
  /// cached copy at all, so the caller can show the offline screen.
  Future<AppConfig> load() async {
    try {
      return await fetch();
    } catch (_) {
      final fallback = cached();
      if (fallback != null) return fallback;
      rethrow;
    }
  }
}
