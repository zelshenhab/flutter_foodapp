import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/common/widgets/auth_language_button.dart';
import 'package:pinput/pinput.dart';
import '../../../core/services/notification_service.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../root/app_shell.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class LoginOtpPage extends StatefulWidget {
  const LoginOtpPage({super.key});

  @override
  State<LoginOtpPage> createState() => _LoginOtpPageState();
}

class _LoginOtpPageState extends State<LoginOtpPage>
    with SingleTickerProviderStateMixin {
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  bool _pinError = false;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void dispose() {
    _shake.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  /// Wrong code → boxes turn red, shake, buzz, then clear for a new try.
  Future<void> _onWrongCode() async {
    HapticFeedback.heavyImpact();
    setState(() => _pinError = true);
    await _shake.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    _pin.clear();
    context.read<AuthBloc>().add(AuthOtpChanged(''));
    setState(() => _pinError = false);
    _pinFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            BlocConsumer<AuthBloc, AuthState>(
              listenWhen: (p, c) => p.step != c.step || p.error != c.error,
              listener: (context, state) async {
                if (state.error != null) {
                  AppToast.error(context, state.error!);
                  // Shake only for a wrong code — not for network errors.
                  if (state.error == context.l10n.invalidCode) _onWrongCode();
                }

                if (state.step == AuthStep.enterInfo) {
                  Navigator.pop(context);
                }

                if (state.step == AuthStep.success) {
                  await NotificationService.showLoginNotification(
                    title: context.l10n.appName,
                    body: context.l10n.loginNotificationBody,
                  );
                  final fullName = state.name.trim();
                  if (!context.mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AppShell(
                        initialName: fullName.isEmpty ? state.name : fullName,
                        initialEmail: state.email,
                      ),
                    ),
                    (_) => false,
                  );
                }
              },
              builder: (context, state) {
                final canResend = state.resendIn == 0 && !state.loading;
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const _BrandTitle(),
                          const SizedBox(height: 28),
                          Text(
                            l10n.enterOtp,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.codeSentTo(state.email),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 24),
                          LayoutBuilder(
                            builder: (context, c) {
                              // 6 boxes must fit narrow phones too.
                              final box = ((c.maxWidth - 5 * 8) / 6).clamp(
                                40.0,
                                56.0,
                              );

                              PinTheme theme(Color border, {Color? fill}) =>
                                  PinTheme(
                                    width: box,
                                    height: box + 4,
                                    textStyle: const TextStyle(
                                      fontSize: 20,
                                      color: AppColors.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    decoration: BoxDecoration(
                                      color: fill ?? AppColors.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: border),
                                    ),
                                  );

                              return AnimatedBuilder(
                                animation: _shake,
                                builder: (context, child) {
                                  // decaying sine → natural shake
                                  final t = _shake.value;
                                  final dx =
                                      math.sin(t * math.pi * 6) * 12 * (1 - t);
                                  return Transform.translate(
                                    offset: Offset(dx, 0),
                                    child: child,
                                  );
                                },
                                child: Pinput(
                                  length: 6,
                                  controller: _pin,
                                  focusNode: _pinFocus,
                                  autofocus: true,
                                  separatorBuilder: (_) =>
                                      const SizedBox(width: 8),
                                  forceErrorState: _pinError,
                                  hapticFeedbackType:
                                      HapticFeedbackType.selectionClick,
                                  animationDuration: Motion.fast,
                                  pinAnimationType: PinAnimationType.scale,
                                  onChanged: (v) => context
                                      .read<AuthBloc>()
                                      .add(AuthOtpChanged(v)),
                                  // Auto-submit when all 6 digits are in.
                                  onCompleted: (_) =>
                                      // Events are handled in order, so the last
                                      // digit is in the state before this runs.
                                      context.read<AuthBloc>().add(
                                        AuthVerifyPressed(),
                                      ),
                                  defaultPinTheme: theme(AppColors.border),
                                  focusedPinTheme: theme(AppColors.accent),
                                  submittedPinTheme: theme(
                                    AppColors.accent.withValues(alpha: 0.5),
                                  ),
                                  errorPinTheme: theme(
                                    AppColors.error,
                                    fill: AppColors.error.withValues(
                                      alpha: 0.08,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: state.canVerify
                                  ? () => context.read<AuthBloc>().add(
                                      AuthVerifyPressed(),
                                    )
                                  : null,
                              child: state.loading
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(l10n.verify),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            children: [
                              Text(
                                l10n.didNotGetCode,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              TextButton(
                                onPressed: canResend
                                    ? () => context.read<AuthBloc>().add(
                                        AuthResendCode(),
                                      )
                                    : null,
                                child: Text(
                                  canResend
                                      ? l10n.resendCode
                                      : l10n.resendIn(state.resendIn),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const PositionedDirectional(
              top: 8,
              end: 16,
              child: AuthLanguageButton(),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandTitle extends StatelessWidget {
  const _BrandTitle();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [AppColors.accent, Color.fromARGB(255, 198, 167, 66)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(bounds),
      child: Text(
        context.l10n.appName,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
          color: Colors.white,
        ),
      ),
    );
  }
}
