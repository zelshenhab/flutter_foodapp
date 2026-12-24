import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../l10n/locale_cubit.dart';

/// Turns any error (Dio, socket, timeout, ...) into a short, localized
/// message that is safe to show to the user.
///
/// [fallback] is used for "business" errors (4xx) where the screen already has
/// a more specific message, e.g. "Failed to add item".
String friendlyError(Object error, {String? fallback}) {
  final l10n = LocaleCubit.l10n;

  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return l10n.timeoutError;
      case DioExceptionType.connectionError:
        return l10n.noInternetError;
      case DioExceptionType.unknown:
        if (error.error is SocketException) return l10n.noInternetError;
        break;
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode ?? 0;
        if (status == 429) return l10n.tooManyAttempts;
        final msg = serverErrorMessage(error) ?? '';
        if (status == 409 && msg.startsWith('Sold out today:')) {
          return l10n.soldOutItems(msg.substring(15).trim());
        }
        if (status == 409 && msg.startsWith('Branch is closed')) {
          final m = RegExp(r'until (\d\d:\d\d)').firstMatch(msg);
          return l10n.branchClosedError(m?.group(1));
        }
        if (status >= 500) return l10n.serverError;
        break;
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
        break;
    }
  }

  if (error is SocketException) return l10n.noInternetError;
  if (error is TimeoutException) return l10n.timeoutError;

  return fallback ?? l10n.somethingWentWrong;
}

/// HTTP status of a failed request, if any.
int? errorStatusCode(Object error) =>
    error is DioException ? error.response?.statusCode : null;

/// Server-provided message (`message` or `error` field), if any.
/// Use only for logging / matching — not for showing to users directly.
String? serverErrorMessage(Object error) {
  if (error is! DioException) return null;
  final data = error.response?.data;
  if (data is Map) {
    final msg = data['message'] ?? data['error'];
    if (msg is String && msg.isNotEmpty) return msg;
  }
  return null;
}

/// True when the failure is about connectivity rather than the request itself.
bool isNetworkError(Object error) {
  if (error is SocketException || error is TimeoutException) return true;
  if (error is DioException) {
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.error is SocketException;
  }
  return false;
}
