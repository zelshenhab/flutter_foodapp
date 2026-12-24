import 'package:dio/dio.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_bloc.dart';
import 'package:flutter_foodapp/presentation/auth/data/auth_service_contract.dart';
import 'package:flutter_foodapp/presentation/auth/pages/login_info_page.dart';
import 'package:flutter_foodapp/presentation/auth/pages/login_otp_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Never signs in (a wrong code), so the screens stay testable.
class _FakeAuth implements IAuthService {
  final requests = <String>[];
  final codes = <String>[];

  @override
  Future<RequestOtpResult> requestCode({
    required String email,
    String? name,
  }) async {
    requests.add('$email|${name ?? ''}');
    return RequestOtpResult(requestId: 'req', ttl: 900);
  }

  @override
  Future<VerifyOtpResult> verifyCode({
    required String email,
    required String requestId,
    required String code,
  }) async {
    codes.add(code);
    final req = RequestOptions(path: '/auth/verify');
    throw DioException(
      requestOptions: req,
      response: Response(requestOptions: req, statusCode: 400),
      type: DioExceptionType.badResponse,
    );
  }

  @override
  Future<VerifyOtpResult> deviceLogin({
    required String email,
    required String deviceToken,
  }) async =>
      throw UnimplementedError();
}

Future<_FakeAuth> _pump(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  t.view.physicalSize = const Size(360, 760);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final fake = _FakeAuth();
  await t.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleCubit()),
        BlocProvider(create: (_) => AuthBloc(fake)),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ru')],
        routes: {'/home': (_) => const Scaffold(body: Text('HOME'))},
        home: const LoginInfoPage(),
      ),
    ),
  );
  await t.pumpAndSettle();
  return fake;
}

Finder _field(String label) =>
    find.widgetWithText(TextField, label);

/// Scrolls to it first (the page is taller than a small phone).
Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

/// The code screen has a ticking resend timer, so it never "settles".
Future<void> _wait(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _requestCode(WidgetTester t, {String? name}) async {
  await t.enterText(_field('Email'), 'ivan@example.com');
  if (name != null) await t.enterText(_field('Имя'), name);
  await _tap(t, find.byType(Checkbox));
  await t.pump();
  await _tap(t, find.text('Получить код'));
  await _wait(t);
}

void main() {
  testWidgets('new customer: email + name + consent → code screen', (t) async {
    final fake = await _pump(t);
    expect(find.byType(Image), findsWidgets); // logo
    // Button waits for the fields and the consent.
    expect(
      t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    await _requestCode(t, name: 'Иван');
    expect(fake.requests, ['ivan@example.com|Иван']);
    expect(find.byType(LoginOtpPage), findsOneWidget);
    expect(find.text('Код отправлен на ivan@example.com'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('consent hint shows only when it is the missing piece',
      (t) async {
    await _pump(t);
    const hint = 'Чтобы продолжить, подтвердите согласие с документами.';
    expect(find.text(hint), findsNothing);
    await t.enterText(_field('Email'), 'ivan@example.com');
    await t.enterText(_field('Имя'), 'Иван');
    await t.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    await _tap(t, find.byType(Checkbox));
    await t.pumpAndSettle();
    expect(find.text(hint), findsNothing);
  });

  testWidgets('returning customer signs in with email only', (t) async {
    final fake = await _pump(t);
    await _tap(t, find.text('Войти'));
    await t.pumpAndSettle();
    expect(_field('Имя'), findsNothing);
    await _requestCode(t);
    expect(fake.requests, ['ivan@example.com|']);
    expect(find.byType(LoginOtpPage), findsOneWidget);
  });

  testWidgets('guest goes straight to the app', (t) async {
    await _pump(t);
    await _tap(t, find.text('Продолжить как гость'));
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('clear button empties the field', (t) async {
    await _pump(t);
    await t.enterText(_field('Email'), 'x@y.z');
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(find.text('x@y.z'), findsNothing);
  });

  testWidgets('back from the code screen keeps the email; asking again reopens it',
      (t) async {
    final fake = await _pump(t);
    await _requestCode(t, name: 'Иван');
    await t.tap(find.byIcon(Icons.arrow_back_rounded));
    await _wait(t);
    expect(find.byType(LoginOtpPage), findsNothing);
    expect(find.text('ivan@example.com'), findsOneWidget);

    // "Change" link → back as well.
    await _tap(t, find.text('Получить код'));
    await _wait(t);
    expect(find.byType(LoginOtpPage), findsOneWidget);
    await t.tap(find.text('Изменить'));
    await _wait(t);
    expect(find.byType(LoginOtpPage), findsNothing);

    // System back (Android / iOS swipe) does the same.
    await _tap(t, find.text('Получить код'));
    await _wait(t);
    expect(find.byType(LoginOtpPage), findsOneWidget);
    await t.binding.handlePopRoute();
    await _wait(t);
    expect(find.byType(LoginOtpPage), findsNothing);
    expect(fake.requests.length, 3);
  });

  testWidgets('paste code fills the boxes and checks it', (t) async {
    final fake = await _pump(t);
    await _requestCode(t, name: 'Иван');
    var clip = 'Ваш код для входа: 482913. Никому не сообщайте.';
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': clip} : null,
    );
    await _tap(t, find.text('Вставить код'));
    await _wait(t);
    expect(fake.codes, ['482913']);
    // Wrong code → boxes shake and clear for a new try.
    await t.pump(const Duration(seconds: 2));

    clip = 'нет цифр';
    await _tap(t, find.text('Вставить код'));
    await _wait(t);
    expect(fake.codes.length, 1);
    await t.pump(const Duration(seconds: 4));
  });
}
