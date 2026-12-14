import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_bloc.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_event.dart';
import 'package:flutter_foodapp/presentation/auth/data/auth_service_contract.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoAuth implements IAuthService {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      'auth_token': 'a',
      'refresh_token': 'r',
      'user_email': 'x@y.z',
    });
  });

  test('sign out clears the session at once and is remembered', () async {
    expect(await AuthSession.isLoggedIn(), isTrue);
    expect(await AuthSession.wasSignedOut(), isFalse);

    final bloc = AuthBloc(_NoAuth());
    bloc.add(AuthLogoutRequested());
    // Local sign-out must not wait for the server.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(await AuthSession.isLoggedIn(), isFalse);
    expect(
      await const FlutterSecureStorage().read(key: 'refresh_token'),
      isNull,
    );
    expect(await AuthSession.wasSignedOut(), isTrue);
    await bloc.close();
  });

  test('choosing guest / signing in again forgets it', () async {
    await AuthSession.setSignedOut(true);
    await AuthSession.setSignedOut(false);
    expect(await AuthSession.wasSignedOut(), isFalse);
  });
}
