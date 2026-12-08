import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibe/config/constants.dart';
import 'package:vibe/models/app_config_model.dart';
import 'package:vibe/services/api_exception.dart';

void main() {
  group('AppConfig.fromJson', () {
    test('parses settings and lists', () {
      final c = AppConfig.fromJson(const {
        'settings': {'max_bio_length': 240, 'events_enabled': false, 'app_display_name': 'Vibe'},
        'lists': {
          'interests': [
            {'value': 'Music', 'label': 'Music', 'metadata': {}},
            {'value': 'Chess', 'label': 'Chess', 'metadata': {}},
          ],
          'event_categories': [
            {'value': 'yoga', 'label': 'Yoga', 'metadata': {'mode': 'offline'}},
          ],
        },
      });
      expect(c.maxBioLength, 240);
      expect(c.eventsEnabled, isFalse);
      expect(c.appDisplayName, 'Vibe');
      expect(c.interests.map((o) => o.value), ['Music', 'Chess']);
      expect(c.eventCategories.single.metadata['mode'], 'offline');
    });

    test('tolerates a completely empty payload', () {
      final c = AppConfig.fromJson(const {});
      expect(c.settings, isEmpty);
      // Interests still resolve, because an empty dropdown is worse than a
      // stale one.
      expect(c.interests, isNotEmpty);
    });

    test('tolerates null lists and missing labels', () {
      final c = AppConfig.fromJson(const {
        'settings': null,
        'lists': {
          'interests': null,
          'generations': [
            {'value': 'gen_z'},
          ],
        },
      });
      expect(c.generations.single.label, 'gen_z', reason: 'label falls back to value');
      expect(c.interests, isNotEmpty);
    });

    test('round-trips through toJson — this is what gets cached offline', () {
      final original = AppConfig.fromJson(const {
        'settings': {'max_bio_length': 321, 'maintenance_mode': true},
        'lists': {
          'interests': [
            {'value': 'Music', 'label': 'Live Music', 'metadata': {'x': 1}},
          ],
        },
      });
      final restored = AppConfig.fromJson(original.toJson());
      expect(restored.maxBioLength, 321);
      expect(restored.maintenanceMode, isTrue);
      expect(restored.interests.single.label, 'Live Music');
      expect(restored.interests.single.metadata['x'], 1);
    });
  });

  group('typed reads fall back safely', () {
    final empty = AppConfig.fromJson(const {});

    test('every named setting falls back to its compiled default', () {
      expect(empty.maxBioLength, AppConstants.maxBioLength);
      expect(empty.minInterests, AppConstants.minInterests);
      expect(empty.otpResendSeconds, AppConstants.otpResendSeconds);
      expect(empty.eventsEnabled, isTrue);
      expect(empty.gamesEnabled, isTrue);
      expect(empty.maintenanceMode, isFalse);
      expect(empty.appDisplayName, 'Gather');
    });

    test('otpLength is NOT configurable — the backend emits 6 digits', () {
      final c = AppConfig.fromJson(const {'settings': {'otp_length': 4}});
      expect(c.otpLength, AppConstants.otpLength,
          reason: 'a configurable OTP length would lock users out');
    });

    test('a wrong-typed value falls back rather than crashing', () {
      final c = AppConfig.fromJson(const {
        'settings': {'max_bio_length': 'nonsense', 'events_enabled': 'maybe'},
      });
      expect(c.maxBioLength, AppConstants.maxBioLength);
      expect(c.eventsEnabled, isTrue);
    });

    test('numeric strings are accepted (HTML forms send strings)', () {
      final c = AppConfig.fromJson(const {'settings': {'max_bio_length': '150'}});
      expect(c.maxBioLength, 150);
    });

    test('a real false / 0 / empty string is kept, not treated as missing', () {
      final c = AppConfig.fromJson(const {
        'settings': {'events_enabled': false, 'min_interests': 0, 'announcement_banner': ''},
      });
      expect(c.eventsEnabled, isFalse);
      expect(c.minInterests, 0);
      expect(c.announcementBanner, '');
    });

    test('string booleans from the admin form are coerced', () {
      final c = AppConfig.fromJson(const {
        'settings': {'games_enabled': 'false', 'discover_enabled': 'true'},
      });
      expect(c.gamesEnabled, isFalse);
      expect(c.discoverEnabled, isTrue);
    });
  });

  group('list lookups', () {
    test('an unknown list is empty, not an error', () {
      expect(AppConfig.fromJson(const {}).list('nope'), isEmpty);
    });

    test('an empty server list falls back to the compiled interests', () {
      final c = AppConfig.fromJson(const {'lists': {'interests': []}});
      expect(c.interests.length, AppConstants.interestTags.length);
    });

    test('event categories have no compiled fallback in the model', () {
      // create_event_screen supplies its own mode-aware fallback; the model
      // must not invent categories the server never sent.
      expect(AppConfig.fromJson(const {}).eventCategories, isEmpty);
    });

    test('labels() returns display strings', () {
      final c = AppConfig.fromJson(const {
        'lists': {
          'generations': [
            {'value': 'gen_z', 'label': 'Gen Z'},
          ],
        },
      });
      expect(c.labels('generations'), ['Gen Z']);
    });
  });

  group('ApiException.isOffline', () {
    DioException dio(DioExceptionType type, {Object? error, Response<dynamic>? response}) {
      return DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: type,
        error: error,
        response: response,
      );
    }

    test('connection failures and timeouts count as offline', () {
      for (final t in [
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(ApiException.isOffline(dio(t)), isTrue, reason: t.name);
      }
    });

    test('a socket failure with no response counts as offline', () {
      expect(
        ApiException.isOffline(
          dio(DioExceptionType.unknown, error: const SocketException('no route')),
        ),
        isTrue,
      );
    });

    test('a server error is NOT offline — the server answered', () {
      final res = Response<dynamic>(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 500,
      );
      expect(ApiException.isOffline(dio(DioExceptionType.badResponse, response: res)), isFalse);
      expect(ApiException.isOffline(dio(DioExceptionType.cancel)), isFalse);
      expect(
        ApiException.isOffline(dio(DioExceptionType.unknown, response: res)),
        isFalse,
        reason: 'a response means it reached the server',
      );
    });

    test('fromDio propagates the flag', () {
      final e = ApiException.fromDio(dio(DioExceptionType.connectionError));
      expect(e.isNetworkError, isTrue);
      expect(e.message, contains('connection'));
    });

    test('a server-provided message keeps isNetworkError false', () {
      final res = Response<dynamic>(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 400,
        data: {'success': false, 'message': 'Validation failed', 'code': 'VALIDATION_ERROR'},
      );
      final e = ApiException.fromDio(dio(DioExceptionType.badResponse, response: res));
      expect(e.isNetworkError, isFalse);
      expect(e.message, 'Validation failed');
      expect(e.code, 'VALIDATION_ERROR');
    });
  });
}
