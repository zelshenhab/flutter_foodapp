import 'dart:async';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import 'package:flutter_foodapp/repos/auth_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_event.dart';
import 'auth_state.dart';

// Use the shared contract + real/mock services
import '../data/auth_service_contract.dart';
import '../../../core/api_client.dart'; // global dio to set Authorization header

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final IAuthService service;
  Timer? _timer;

  final AuthRepository repo = AuthRepository();

  AuthBloc(this.service) : super(const AuthState()) {
    super.on<AuthStarted>((e, emit) => emit(const AuthState()));

    super.on<AuthNameChanged>(
      (e, emit) => emit(state.copyWith(name: e.name, error: null)),
    );
    super.on<AuthEmailChanged>(
      (e, emit) => emit(state.copyWith(email: e.email, error: null)),
    );

    super.on<AuthRequestCodePressed>(_onRequestCode);

    super.on<AuthOtpChanged>(
      (e, emit) => emit(state.copyWith(otp: e.otp, error: null)),
    );

    super.on<AuthVerifyPressed>(_onVerify);
    super.on<AuthResendCode>(_onResend);
    super.on<AuthEditEmailRequested>((e, emit) {
      _timer?.cancel();
      // Back to the first screen; asking for a code again then opens the
      // code screen again (the step really changes).
      emit(
        state.copyWith(
          step: AuthStep.enterInfo,
          otp: '',
          loading: false,
          error: null,
          resendIn: 0,
        ),
      );
    });

    super.on<AuthResendTick>(_onResendTick);
    super.on<AuthLogoutRequested>(_onLogout);
    super.on<AuthDeleteAccountRequested>(_onDeleteAccount);
  }

  // Request OTP
  Future<void> _onRequestCode(
    AuthRequestCodePressed e,
    Emitter<AuthState> emit,
  ) async {
    if (!state.canGetCode) return;

    emit(state.copyWith(loading: true, error: null));

    // Trusted device: this phone already logged in to this email with a code,
    // so skip the OTP and sign straight in.
    if (await _tryDeviceLogin(emit)) return;

    try {
      final res = await service.requestCode(
        email: state.email,
        name: state.name.trim().isEmpty ? null : state.name.trim(),
      );

      emit(
        state.copyWith(
          loading: false,
          step: AuthStep.verifyOtp,
          codeSent: true,
          resendIn: 60,
          requestId: res.requestId, // required for /verify
          devCode: res.devCode, // handy in dev; ignore in prod UI
        ),
      );

      _startTimer();
    } catch (err) {
      debugPrint('❌ Request OTP error: $err');
      emit(
        state.copyWith(
          loading: false,
          error: friendlyError(err, fallback: LocaleCubit.l10n.sendCodeFailed),
        ),
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      add(AuthResendTick());
    });
  }

  void _onResendTick(AuthResendTick e, Emitter<AuthState> emit) {
    final current = state.resendIn;
    if (current <= 0) {
      _timer?.cancel();
      emit(state.copyWith(resendIn: 0));
      return;
    }
    final next = current - 1;
    if (next == 0) _timer?.cancel();
    emit(state.copyWith(resendIn: next));
  }

  // Resend OTP
  Future<void> _onResend(AuthResendCode e, Emitter<AuthState> emit) async {
    if (state.resendIn > 0 || state.loading) return;

    emit(state.copyWith(loading: true, error: null));
    try {
      final res = await service.requestCode(
        email: state.email,
        name: state.name,
      );

      emit(
        state.copyWith(
          loading: false,
          codeSent: true,
          resendIn: 60,
          requestId: res.requestId,
          devCode: res.devCode,
        ),
      );

      _startTimer();
    } catch (err) {
      debugPrint('❌ Resend OTP error: $err');
      emit(
        state.copyWith(
          loading: false,
          codeSent: false,
          error: friendlyError(err, fallback: LocaleCubit.l10n.sendCodeFailed),
        ),
      );
    }
  }

  // Verify OTP
  Future<void> _onVerify(AuthVerifyPressed e, Emitter<AuthState> emit) async {
    if (!state.canVerify) return;
    if (state.requestId == null || state.requestId!.isEmpty) {
      emit(state.copyWith(error: LocaleCubit.l10n.noRequestId));
      return;
    }

    emit(state.copyWith(loading: true, error: null));

    try {
      final res = await service.verifyCode(
        email: state.email,
        requestId: state.requestId!,
        code: state.otp,
      );

      await _saveSession(res);
      _timer?.cancel();
      emit(state.copyWith(loading: false, step: AuthStep.success));
    } catch (err) {
      debugPrint('❌ Verify OTP error: $err');
      emit(state.copyWith(loading: false, error: _verifyErrorMessage(err)));
    }
  }

  static String _deviceKey(String email) =>
      'trusted_device:${email.trim().toLowerCase()}';

  /// Returns true when the user was signed in (or a network error was shown)
  /// and the OTP request should be skipped.
  Future<bool> _tryDeviceLogin(Emitter<AuthState> emit) async {
    const storage = FlutterSecureStorage();
    final key = _deviceKey(state.email);
    final deviceToken = await storage.read(key: key);
    if (deviceToken == null || deviceToken.isEmpty) return false;

    try {
      final res = await service.deviceLogin(
        email: state.email.trim(),
        deviceToken: deviceToken,
      );
      await _saveSession(res);
      emit(state.copyWith(loading: false, step: AuthStep.success));
      return true;
    } catch (err) {
      debugPrint('Trusted-device login failed: $err');
      if (isNetworkError(err)) {
        emit(state.copyWith(loading: false, error: friendlyError(err)));
        return true;
      }
      // Not trusted any more (expired, account deleted/blocked, server
      // without this feature...) — forget it and fall back to the code.
      await storage.delete(key: key);
      return false;
    }
  }

  Future<void> _saveSession(VerifyOtpResult res) async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'auth_token', value: res.accessToken);
    await storage.write(key: 'refresh_token', value: res.refreshToken);
    await storage.write(key: 'user_email', value: state.email);
    await AuthSession.setSignedOut(false);
    final deviceToken = res.deviceToken;
    if (deviceToken != null && deviceToken.isNotEmpty) {
      await storage.write(key: _deviceKey(state.email), value: deviceToken);
    }

    // Set Authorization header for the global dio instance (for immediate use)
    dio.options.headers['Authorization'] = 'Bearer ${res.accessToken}';
    resetAuthRedirectFlag();
  }

  /// Maps the verify-OTP failure to the right message instead of always
  /// saying "invalid code" (e.g. no internet, expired code, too many tries).
  String _verifyErrorMessage(Object err) {
    final l10n = LocaleCubit.l10n;
    if (isNetworkError(err)) return friendlyError(err);

    final status = errorStatusCode(err);
    final msg = (serverErrorMessage(err) ?? '').toLowerCase();

    if (status == 429) return l10n.tooManyAttempts;
    if (msg.contains('expired')) return l10n.codeExpired;
    if (status != null && status >= 500) return l10n.serverError;
    return l10n.invalidCode;
  }

  Future<void> _clearLocalSession() async {
    const storage = FlutterSecureStorage();
    await storage.delete(key: 'auth_token');
    await storage.delete(key: 'refresh_token');
    await storage.delete(key: 'user_email');
    dio.options.headers.remove('Authorization');
  }

  Future<void> _onLogout(AuthLogoutRequested e, Emitter<AuthState> emit) async {
    String? refreshToken;
    try {
      refreshToken = await const FlutterSecureStorage().read(
        key: 'refresh_token',
      );
    } catch (_) {}
    // Sign out on this phone first, so closing / reloading the app right
    // after can't bring the old session back.
    await _clearLocalSession();
    await AuthSession.setSignedOut(true);
    emit(state.copyWith(step: AuthStep.enterInfo));
    if (refreshToken == null) return;
    try {
      // Best effort: revoke on the server too.
      await repo.logout(refreshToken);
    } catch (err) {
      debugPrint('Logout request failed (signed out locally): $err');
    }
  }

  Future<void> _onDeleteAccount(
    AuthDeleteAccountRequested e,
    Emitter<AuthState> emit,
  ) async {
    try {
      const storage = FlutterSecureStorage();
      final email = await storage.read(key: 'user_email');
      await repo.deleteAccount();
      if (email != null) await storage.delete(key: _deviceKey(email));
      await _clearLocalSession();
      await AuthSession.setSignedOut(true);
      emit(state.copyWith(step: AuthStep.enterInfo));
      e.completer?.complete(true);
    } catch (err) {
      debugPrint('Delete account error: $err');
      e.completer?.complete(false);
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
