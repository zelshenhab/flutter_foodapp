import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/payments/pages/payment_success_page.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_bloc.dart';
import 'package:flutter_foodapp/presentation/profile/models/user_profile.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/profile_header.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';

Widget _l10nApp(Widget home, {ThemeData? theme}) => MaterialApp(
      theme: theme ?? buildAppTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ru')],
      home: home,
    );

class _Config extends AppConfigCubit {
  _Config(AppConfig c) {
    emit(c);
  }
}

void main() {
  testWidgets('payment success: check animates, buttons visible', (t) async {
    LoyaltyRules.debugSetPointsPerThousand(50);
    // Small phone first: everything must fit without overflow.
    for (final size in const [Size(320, 568), Size(400, 860)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(_l10nApp(
        BlocProvider<AppConfigCubit>(
          create: (_) => _Config(const AppConfig(prepMinutes: 20)),
          child: const PaymentSuccessPage(orderId: 1234, total: 2500),
        ),
      ));
      await t.pump(const Duration(milliseconds: 200));
      await t.pumpAndSettle();
      expect(find.text('Заказ №1234'), findsOneWidget);
      expect(find.text('Будет готов примерно через 20 мин'), findsOneWidget);
      expect(find.text('+125 баллов на ваш счёт'), findsOneWidget);
      expect(find.text('Отследить заказ'), findsOneWidget);
      expect(find.text('Вернуться в меню'), findsOneWidget);
      expect(t.takeException(), isNull);
      // Let the delayed store-rating check run (it does nothing here).
      await t.pump(const Duration(seconds: 3));
    }
    t.view.reset();
  });

  testWidgets('profile header shows initials', (t) async {
    await t.pumpWidget(_l10nApp(
      BlocProvider(
        create: (_) => ProfileBloc(),
        child: Scaffold(
          body: ProfileHeader(
            profile: UserProfile(
              name: 'Иван Петров',
              email: 'ivan@example.com',
              address: '',
              notifications: true,
              languageCode: 'ru',
            ),
            onEdit: () {},
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.text('ИП'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('initials fallbacks', () {
    expect(ProfileHeader.initials('-', 'zed@x.com'), 'Z');
    expect(ProfileHeader.initials('', null), '?');
    expect(ProfileHeader.initials('Anna', null), 'A');
  });
}
