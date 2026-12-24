// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/common/widgets/auth_language_button.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_bloc.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_state.dart';
import 'package:flutter_foodapp/presentation/profile/models/loyalty_entry.dart';
import 'package:flutter_foodapp/presentation/profile/pages/profile_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_foodapp/presentation/profile/widgets/logout_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pump(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(400, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final pb = ProfileBloc()
      ..emit(const ProfileState(
        name: 'Иван Петров',
        email: 'ivan@example.com',
        loyaltyPoints: 450,
        loyaltyHistory: [LoyaltyEntry(type: 'earned', points: 15, orderId: 171)],
      ));
    await t.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleCubit()),
        BlocProvider(create: (_) => BranchCubit()),
        BlocProvider(create: (_) => FavoritesCubit()),
        BlocProvider.value(value: pb),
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
        home: const ProfilePage(),
      ),
    ));
    await t.pumpAndSettle();
  }

  testWidgets('profile: name once, big points, no notifications switch', (t) async {
    await pump(t);
    expect(find.text('Иван Петров'), findsOneWidget);
    expect(find.text('450'), findsOneWidget);
    expect(find.text('За заказ #171'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('logout asks first; cancel keeps the customer signed in', (t) async {
    await pump(t);
    await t.tap(find.text('Выйти из аккаунта'));
    await t.pumpAndSettle();
    expect(find.byType(LogoutDialog), findsOneWidget);
    await t.ensureVisible(find.text('Отмена'));
    await t.pumpAndSettle();
    await t.tap(find.text('Отмена'));
    await t.pumpAndSettle();
    expect(find.byType(LogoutDialog), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
  });

  testWidgets('edit sheet has only the name (email is the sign-in address)', (t) async {
    await pump(t);
    await t.tap(find.byIcon(Icons.edit_outlined));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('language row and picker show a flag for each language', (t) async {
    await pump(t);
    expect(find.byType(LanguageFlag), findsOneWidget);
    await t.tap(find.text('Язык'));
    await t.pumpAndSettle();
    expect(find.byType(LanguageFlag), findsNWidgets(1 + LocaleCubit.supportedCodes.length));
    expect(t.takeException(), isNull);
  });
}
