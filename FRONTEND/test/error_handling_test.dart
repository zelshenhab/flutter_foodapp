import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _dio({DioExceptionType? type, int? status, Object? data, Object? error}) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: type ?? DioExceptionType.badResponse,
    error: error,
    response: status == null
        ? null
        : Response(requestOptions: req, statusCode: status, data: data),
  );
}

void main() {
  final l10n = LocaleCubit.l10n; // defaults to 'ru'

  group('friendlyError', () {
    test('no connection', () {
      expect(friendlyError(_dio(type: DioExceptionType.connectionError)),
          l10n.noInternetError);
      expect(
          friendlyError(_dio(
              type: DioExceptionType.unknown,
              error: const SocketException('x'))),
          l10n.noInternetError);
    });

    test('timeouts', () {
      expect(friendlyError(_dio(type: DioExceptionType.receiveTimeout)),
          l10n.timeoutError);
      expect(friendlyError(_dio(type: DioExceptionType.transformTimeout)),
          l10n.timeoutError);
    });

    test('5xx and 429', () {
      expect(friendlyError(_dio(status: 500)), l10n.serverError);
      expect(friendlyError(_dio(status: 429)), l10n.tooManyAttempts);
    });

    test('4xx uses the screen fallback', () {
      expect(friendlyError(_dio(status: 400), fallback: 'custom'), 'custom');
      expect(friendlyError(Exception('boom')), l10n.somethingWentWrong);
    });

    test('server message and status helpers', () {
      final e = _dio(status: 400, data: {'message': 'Code expired'});
      expect(serverErrorMessage(e), 'Code expired');
      expect(errorStatusCode(e), 400);
      expect(isNetworkError(e), isFalse);
    });
  });

  group('CartState.copyWith', () {
    test('can clear promoCode and promoError back to null', () {
      const s = CartState(promoCode: 'SALE', promoError: 'bad');
      final cleared = s.copyWith(promoCode: null, promoError: null);
      expect(cleared.promoCode, isNull);
      expect(cleared.promoError, isNull);
    });

    test('keeps promo values when not passed', () {
      const s = CartState(promoCode: 'SALE');
      expect(s.copyWith(loading: true).promoCode, 'SALE');
    });
  });
}
