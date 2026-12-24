import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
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
import '../widgets/auth_background.dart';
import '../widgets/auth_brand_header.dart';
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

  /// Back to the email screen (button, Android back, iOS swipe): the bloc
  /// goes back a step and the listener below closes this page.
  void _editEmail() {
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(AuthEditEmailRequested());
  }

  /// Fills the boxes from a code copied out of the email.
  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final m = RegExp(r'\b(\d{6})\b').firstMatch(data?.text ?? '');
    if (m == null) {
      AppToast.info(context, context.l10n.noCodeInClipboard);
      return;
    }
    // Pinput's onCompleted then submits it, like typing the last digit.
    _pin.setText(m.group(1)!);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _editEmail();
      },
      child: Scaffold(
        body: AuthBackground(
          child: SafeArea(
            child: Stack(
              children: [
                BlocConsumer<AuthBloc, AuthState>(
                  listenWhen: (p, c) => p.step != c.step || p.error != c.error,
                  listener: (context, state) async {
                    if (state.error != null) {
                      AppToast.error(context, state.error!);
                      // Shake only for a wrong code — not for network errors.
                      if (state.error == context.l10n.invalidCode) {
                        _onWrongCode();
                      }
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
                            initialName: fullName.isEmpty
                                ? state.name
                                : fullName,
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
                              const FadeSlideIn(
                                child: AuthBrandHeader(
                                  logoSize: 110,
                                  showTagline: false,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                l10n.enterOtp,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    l10n.codeSentTo(state.email),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _editEmail,
                                    child: Text(
                                      l10n.changeEmail,
                                      style: const TextStyle(
                                        color: AppColors.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              LayoutBuilder(
                                builder: (context, c) {
                                  // 6 boxes must fit narrow phones too.
                                  final box = ((c.maxWidth - 5 * 8) / 6).clamp(
                                    40.0,
                                    56.0,
                                  );

                                  PinTheme theme(
                                    Color border, {
                                    Color? fill,
                                    Color? glow,
                                    double width = 1.2,
                                  }) => PinTheme(
                                    width: box,
                                    height: box + 6,
                                    textStyle: const TextStyle(
                                      fontSize: 22,
                                      color: AppColors.text,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    decoration: BoxDecoration(
                                      color: fill ?? AppColors.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: border,
                                        width: width,
                                      ),
                                      boxShadow: [
                                        if (glow != null)
                                          BoxShadow(
                                            color: glow,
                                            blurRadius: 14,
                                          ),
                                      ],
                                    ),
                                  );

                                  return AnimatedBuilder(
                                    animation: _shake,
                                    builder: (context, child) {
                                      // decaying sine → natural shake
                                      final t = _shake.value;
                                      final dx =
                                          math.sin(t * math.pi * 6) *
                                          12 *
                                          (1 - t);
                                      return Transform.translate(
                                        offset: Offset(dx, 0),
                                        child: child,
                                      );
                                    },
                                    // A code reads left to right in every
                                    // language (Arabic included).
                                    child: Directionality(
                                      textDirection: TextDirection.ltr,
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
                                        pinAnimationType:
                                            PinAnimationType.scale,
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
                                        defaultPinTheme: theme(
                                          AppColors.border,
                                        ),
                                        // Active box: gold border + soft glow.
                                        focusedPinTheme: theme(
                                          AppColors.accent,
                                          width: 1.8,
                                          glow: AppColors.accent.withValues(
                                            alpha: 0.30,
                                          ),
                                        ),
                                        // Typed digits: light gold fill.
                                        submittedPinTheme: theme(
                                          AppColors.accent.withValues(
                                            alpha: 0.6,
                                          ),
                                          fill: Color.alphaBlend(
                                            AppColors.accent.withValues(
                                              alpha: 0.12,
                                            ),
                                            AppColors.surface,
                                          ),
                                        ),
                                        errorPinTheme: theme(
                                          AppColors.error,
                                          fill: AppColors.error.withValues(
                                            alpha: 0.08,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton.icon(
                                  onPressed: _pasteCode,
                                  icon: const Icon(
                                    Icons.content_paste_rounded,
                                    size: 18,
                                  ),
                                  label: Text(l10n.pasteCode),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: AppColors.accent
                                        .withValues(alpha: 0.35),
                                    disabledForegroundColor: Colors.white
                                        .withValues(alpha: 0.75),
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
                                      : Text(
                                          l10n.verify,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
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
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 1),
                                    child: Icon(
                                      Icons.mark_email_unread_outlined,
                                      size: 16,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      l10n.checkSpamHint,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textMuted,
                                        height: 1.35,
                                      ),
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
                PositionedDirectional(
                  top: 4,
                  start: 4,
                  child: IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: _editEmail,
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.text,
                  ),
                ),
                const PositionedDirectional(
                  top: 8,
                  end: 16,
                  child: AuthLanguageButton(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
