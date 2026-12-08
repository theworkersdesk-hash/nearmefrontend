import 'dart:io' show SocketException;

import 'package:dio/dio.dart';

/// Normalized API error surfaced to the UI. Mirrors the backend error envelope
/// `{ success:false, message, code?, errors? }`.
class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.code,
    this.fieldErrors,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, String>? fieldErrors;

  /// True when the request never reached the server (no connection, DNS
  /// failure, timeout) as opposed to the server answering with an error.
  ///
  /// Drives the offline screen: a 500 from the API means the server is unwell,
  /// which is a different message to the user than "you are offline".
  final bool isNetworkError;

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      Map<String, String>? fields;
      if (data['errors'] is List) {
        fields = {
          for (final item in (data['errors'] as List))
            if (item is Map && item['field'] != null)
              item['field'].toString(): item['message'].toString(),
        };
      }
      return ApiException(
        data['message'] as String,
        statusCode: e.response?.statusCode,
        code: data['code'] as String?,
        fieldErrors: fields,
      );
    }
    return ApiException(
      _fallbackMessage(e),
      statusCode: e.response?.statusCode,
      isNetworkError: isOffline(e),
    );
  }

  /// Whether a Dio failure means "no network" rather than "server said no".
  ///
  /// `unknown` is included only when there is no response AND the underlying
  /// error is a SocketException — Dio reports DNS and routing failures that
  /// way. A genuine `unknown` with a response is not treated as offline.
  static bool isOffline(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return true;
      case DioExceptionType.unknown:
        return e.response == null && e.error is SocketException;
      default:
        return false;
    }
  }

  static String _fallbackMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Connection timed out. Please try again.';
      case DioExceptionType.connectionError:
        return 'Cannot reach the server. Check your connection.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  String toString() => message;
}
