import 'package:dio/dio.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_bloc.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_event.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_state.dart';
import 'package:flutter_foodapp/presentation/auth/data/auth_service_contract.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuth implements IAuthService {
  int requestCalls = 0;
  int deviceCalls = 0;
  bool deviceRejects = false;

  VerifyOtpResult _session() => VerifyOtpResult(
        accessToken: 'a',
        refreshToken: 'r',
        user: const {'id': 1},
        deviceToken: 'dev-token',
      );

  @override
  Future<RequestOtpResult> requestCode({required String email, String? name}) async {
    requestCalls++;
    return RequestOtpResult(requestId: 'req', ttl: 900);
  }

  @override
  Future<VerifyOtpResult> verifyCode({
    required String email,
    required String requestId,
    required String code,
  }) async =>
      _session();

  @override
  Future<VerifyOtpResult> deviceLogin({
    required String email,
    required String deviceToken,
  }) async {
    deviceCalls++;
    if (deviceRejects) {
      final req = RequestOptions(path: '/auth/device-login');
      throw DioException(
        requestOptions: req,
        response: Response(requestOptions: req, statusCode: 401),
        type: DioExceptionType.badResponse,
      );
    }
    return _session();
  }
}

Future<AuthState> _settle(AuthBloc bloc, bool Function(AuthState) done) =>
    bloc.stream.firstWhere(done).timeout(const Duration(seconds: 2));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('first login asks for a code, then the same phone skips it', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final fake = _FakeAuth();

    // First time: OTP flow, and the device token gets stored.
    var bloc = AuthBloc(fake)..add(const AuthEmailChanged('Me@Mail.com'));
    bloc.add(AuthRequestCodePressed());
    await _settle(bloc, (s) => s.step == AuthStep.verifyOtp);
    bloc.add(const AuthOtpChanged('123456'));
    bloc.add(AuthVerifyPressed());
    await _settle(bloc, (s) => s.step == AuthStep.success);
    expect(fake.requestCalls, 1);
    await bloc.close();

    // Second time, same email (different case): straight in, no code sent.
    bloc = AuthBloc(fake)..add(const AuthEmailChanged('me@mail.com'));
    bloc.add(AuthRequestCodePressed());
    await _settle(bloc, (s) => s.step == AuthStep.success);
    expect(fake.deviceCalls, 1);
    expect(fake.requestCalls, 1);
    await bloc.close();
  });

  test('a different email on the same phone still needs a code', () async {
    FlutterSecureStorage.setMockInitialValues(
        {'trusted_device:me@mail.com': 'dev-token'});
    final fake = _FakeAuth();
    final bloc = AuthBloc(fake)..add(const AuthEmailChanged('other@mail.com'));
    bloc.add(AuthRequestCodePressed());
    await _settle(bloc, (s) => s.step == AuthStep.verifyOtp);
    expect(fake.deviceCalls, 0);
    expect(fake.requestCalls, 1);
    await bloc.close();
  });

  test('a rejected device token is forgotten and falls back to the code',
      () async {
    FlutterSecureStorage.setMockInitialValues(
        {'trusted_device:me@mail.com': 'dev-token'});
    final fake = _FakeAuth()..deviceRejects = true;
    final bloc = AuthBloc(fake)..add(const AuthEmailChanged('me@mail.com'));
    bloc.add(AuthRequestCodePressed());
    await _settle(bloc, (s) => s.step == AuthStep.verifyOtp);
    expect(fake.requestCalls, 1);
    expect(
      await const FlutterSecureStorage().read(key: 'trusted_device:me@mail.com'),
      isNull,
    );
    await bloc.close();
  });
}
