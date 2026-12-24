import 'dart:async';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_foodapp/presentation/common/widgets/offline_banner.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_foodapp/core/services/server_check.dart';
import 'core/l10n/app_localizations.dart';
import 'core/l10n/locale_cubit.dart';
import 'core/l10n/tt_material_fallback.dart';
import 'core/branches/branch_cubit.dart';
import 'core/services/notification_service.dart';
import 'package:flutter_foodapp/core/services/secure_storage.dart';

import 'core/api_client.dart';
import 'presentation/auth/pages/login_info_page.dart';
import 'presentation/common/widgets/app_toast.dart';
import 'presentation/root/app_shell.dart';
import 'presentation/auth/bloc/auth_bloc.dart';
import 'presentation/auth/bloc/auth_event.dart';
import 'presentation/auth/data/real_auth_service.dart';
import 'package:flutter_foodapp/presentation/onboarding/pages/onboarding_page.dart';

Future<void> _preferHighRefreshRate() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await FlutterDisplayMode.setHighRefreshRate();
  } catch (_) {
    // Old Android / emulator without the API: keep the default.
  }
}

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // debugPrint still prints in release builds, where other apps (Android
  // logcat) could read it. Silence it in the store build.
  if (kReleaseMode) debugPrint = (String? message, {int? wrapWidth}) {};
  // Many Android phones (90/120 Hz screens) keep apps at 60 Hz unless they
  // ask; iOS gets the same through Info.plist (ProMotion).
  unawaited(_preferHighRefreshRate());
  // Date names (months, etc.) for ru/en/ar used by core/utils/date_format.dart
  await initializeDateFormatting();

  setupInterceptors(navigatorKey: appNavigatorKey);

  // No Supabase client here: the app talks only to our API server.
  await NotificationService.init();

  final localeCubit = LocaleCubit();
  await localeCubit.load();

  // Branches, maintenance mode, contacts… come from the admin dashboard.
  final appConfigCubit = AppConfigCubit();
  await appConfigCubit.loadCached();
  final branchCubit = BranchCubit()..setBranches(appConfigCubit.state.branches);
  await branchCubit.load();
  appConfigCubit.stream.listen((c) => branchCubit.setBranches(c.branches));
  unawaited(appConfigCubit.refresh());

  final favoritesCubit = FavoritesCubit();
  await favoritesCubit.load();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AuthBloc(RealAuthService())..add(AuthStarted()),
        ),
        BlocProvider.value(value: localeCubit),
        BlocProvider.value(value: branchCubit),
        BlocProvider.value(value: appConfigCubit),
        BlocProvider.value(value: favoritesCubit),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LocaleCubit, Locale>(
      builder: (context, locale) {
        return MaterialApp(
          navigatorKey: appNavigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'Adam & Eve',
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            TtMaterialLocalizationsDelegate(),
            TtCupertinoLocalizationsDelegate(),
            TtWidgetsLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routes: {
            '/login': (_) => const LoginInfoPage(),
            '/onboarding': (_) => const OnboardingPage(),
            '/home': (_) => const AppShell(),
          },
          theme: buildAppTheme(),
          // "No internet" bar above every screen.
          builder: (context, child) =>
              OfflineBanner(child: child ?? const SizedBox.shrink()),
          home: const SplashScreen(),
        );
      },
    );
  }
}

// main.dart (updated SplashScreen)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    // dart:io HttpClient is not available on web — skip the check there.
    if (kIsWeb) {
      await _navigateToNextScreen();
      return;
    }

    final reachable = await ServerCheck.canReachApi();

    if (!mounted) return;

    // Server not reachable (no internet / blocked) → show the help dialog.
    // Note: before, the dialog was only triggered from didChangeDependencies,
    // which does not run after setState — so users got stuck on a blank
    // splash. An active VPN that *can* reach the server is fine: continue.
    if (!reachable) {
      setState(() => _isChecking = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showVpnRequiredDialog();
      });
      return;
    }

    await _navigateToNextScreen();
  }

  Future<void> _navigateToNextScreen() async {
    const storage = appSecureStorage;

    try {
      final refreshToken = await storage.read(key: 'refresh_token');
      final accessToken = await storage.read(key: 'auth_token');

      if (!mounted) return;

      // Renew access token on cold start when we still have a refresh token.
      if (refreshToken != null && refreshToken.isNotEmpty) {
        final ok = await ensureFreshSession();
        if (!mounted) return;
        if (ok) {
          Navigator.pushReplacementNamed(context, '/home');
          return;
        }
        // Refresh failed — fall through to guest/home without forcing login
        // if we somehow still have a usable access token; otherwise home as guest.
      }

      if (accessToken != null && accessToken.isNotEmpty) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        // First launch ever → the short intro, then sign-in.
        if (await OnboardingPage.shouldShow()) {
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/onboarding');
          return;
        }
        // Signed out on purpose → back to sign-in, not the guest menu.
        final signedOut = await AuthSession.wasSignedOut();
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, signedOut ? '/login' : '/home');
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  void _showVpnRequiredDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final l10n = context.l10n;
        return AlertDialog(
          title: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.accent,
                size: 28,
              ),
              const SizedBox(width: 12),
              Flexible(child: Text(l10n.vpnRequired)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.vpnRequiredBody, style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 12),
              Text(
                l10n.vpnCheckHint,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.vpnCheckInternet,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.vpnEnableRestart,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.vpnTryLater,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                // Try again
                Navigator.pop(context);
                setState(() => _isChecking = true);
                _initialize();
              },
              child: Text(l10n.checkAgain),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                AppToast.info(this.context, l10n.pleaseEnableVpnRestart);
                // Android can close the app; iOS does not allow it, so the
                // user just sees the hint and the retry button below.
                Future.delayed(const Duration(seconds: 1), () {
                  if (!kIsWeb &&
                      defaultTargetPlatform == TargetPlatform.android) {
                    SystemNavigator.pop();
                  }
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close),
              label: Text(l10n.closeApp),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Same logo, size and place as the native launch screen, so the
          // hand-over from the system splash is invisible.
          Center(
            child: Image.asset(
              'assets/images/logo_gold.png',
              width: 192,
              height: 192,
              semanticLabel: l10n.appName,
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.55),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isChecking) ...[
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.checkingConnection,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
                if (!_isChecking) ...[
                  // Visible behind/after the dialog so the screen is never blank.
                  TextButton.icon(
                    onPressed: () {
                      setState(() => _isChecking = true);
                      _initialize();
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.checkAgain),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
