import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/common/widgets/slide_fade_route.dart';
import 'package:flutter_foodapp/presentation/common/widgets/auth_language_button.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import 'login_otp_page.dart';
import '../../../core/services/notification_service.dart';
import '../../root/app_shell.dart';
import 'terms_page.dart';
import '../widgets/auth_background.dart';
import '../widgets/auth_brand_header.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class LoginInfoPage extends StatelessWidget {
  const LoginInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LoginInfoView();
  }
}

class _LoginInfoView extends StatefulWidget {
  const _LoginInfoView();

  @override
  State<_LoginInfoView> createState() => _LoginInfoViewState();
}

class _LoginInfoViewState extends State<_LoginInfoView> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();

  bool _agreed = false;

  /// Returning users sign in with email only (no name).
  bool _returningUser = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  void _setReturningUser(bool value) {
    setState(() => _returningUser = value);
    if (value) {
      // Name is optional for returning users; clear bloc name so it isn't sent.
      context.read<AuthBloc>().add(const AuthNameChanged(''));
    } else if (_nameCtrl.text.trim().isNotEmpty) {
      context.read<AuthBloc>().add(AuthNameChanged(_nameCtrl.text));
    }
  }

  void _openTerms({required String title, required String content}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TermsPage(title: title, content: content),
      ),
    );
  }

  bool _fieldsOk(AuthState state) => _returningUser
      ? state.hasValidEmail
      : state.hasValidEmail && state.name.trim().isNotEmpty;

  bool _canSubmit(AuthState state) =>
      _fieldsOk(state) && !state.loading && _agreed;

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(AuthRequestCodePressed());
  }

  /// Professional error toast from the top
  void _showError(String message) {
    AppToast.error(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: Stack(
            children: [
              BlocConsumer<AuthBloc, AuthState>(
                listenWhen: (p, c) => p.step != c.step || p.error != c.error,
                listener: (context, state) async {
                  if (state.error != null) {
                    _showError(state.error!);
                  }

                  // Trusted device signed in without a code. Only react while
                  // this page is on top — the OTP page handles its own success.
                  if (state.step == AuthStep.success &&
                      (ModalRoute.of(context)?.isCurrent ?? false)) {
                    await NotificationService.showLoginNotification(
                      title: context.l10n.appName,
                      body: context.l10n.loginNotificationBody,
                    );
                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppShell(
                          initialName: state.name.trim(),
                          initialEmail: state.email,
                        ),
                      ),
                      (_) => false,
                    );
                    return;
                  }

                  if (state.step == AuthStep.verifyOtp) {
                    Navigator.push(
                      context,
                      SlideFadeRoute(
                        builder: (_) => BlocProvider.value(
                          value: context.read<AuthBloc>(),
                          child: const LoginOtpPage(),
                        ),
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  final fieldsOk = _fieldsOk(state);
                  final canPress = _canSubmit(state);

                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: AutofillGroup(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const FadeSlideIn(child: AuthBrandHeader()),
                              const SizedBox(height: 24),
                              FadeSlideIn(
                                index: 1,
                                child: Column(
                                  children: [
                                    Text(
                                      _returningUser
                                          ? l10n.welcomeBack
                                          : l10n.welcome,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    if (_returningUser) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        l10n.signInWithEmailHint,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: AppColors.textMuted,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              FadeSlideIn(
                                index: 2,
                                child: Column(
                                  children: [
                                    _darkField(
                                      controller: _emailCtrl,
                                      focusNode: _emailFocus,
                                      label: l10n.email,
                                      icon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      autofillHints: const [
                                        AutofillHints.email,
                                      ],
                                      textInputAction: _returningUser
                                          ? TextInputAction.done
                                          : TextInputAction.next,
                                      onSubmitted: () {
                                        if (!_returningUser) {
                                          _nameFocus.requestFocus();
                                        } else if (_canSubmit(state)) {
                                          _submit();
                                        }
                                      },
                                      onChanged: (v) => context
                                          .read<AuthBloc>()
                                          .add(AuthEmailChanged(v)),
                                    ),
                                    AnimatedSize(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      alignment: Alignment.topCenter,
                                      child: _returningUser
                                          ? const SizedBox(
                                              width: double.infinity,
                                            )
                                          : Padding(
                                              padding: const EdgeInsets.only(
                                                top: 14,
                                              ),
                                              child: _darkField(
                                                controller: _nameCtrl,
                                                focusNode: _nameFocus,
                                                label: l10n.name,
                                                icon: Icons
                                                    .person_outline_rounded,
                                                autofillHints: const [
                                                  AutofillHints.name,
                                                ],
                                                textCapitalization:
                                                    TextCapitalization.words,
                                                textInputAction:
                                                    TextInputAction.done,
                                                onSubmitted: () {
                                                  if (_canSubmit(state)) {
                                                    _submit();
                                                  }
                                                },
                                                onChanged: (v) => context
                                                    .read<AuthBloc>()
                                                    .add(AuthNameChanged(v)),
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              FadeSlideIn(
                                index: 3,
                                child: Column(
                                  children: [
                                    _TermsConsentRow(
                                      agreed: _agreed,
                                      onAgreedChanged: (v) =>
                                          setState(() => _agreed = v),
                                      onOpenTerms: () => _openTerms(
                                        title: l10n.termsOfUse,
                                        content: l10n.termsText,
                                      ),
                                      onOpenPrivacy: () => _openTerms(
                                        title: l10n.privacyPolicyTitle,
                                        content: l10n.privacyText,
                                      ),
                                    ),
                                    // Only when the consent is what's missing.
                                    AnimatedSize(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      child: fieldsOk && !_agreed
                                          ? Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Text(
                                                l10n.agreeHint,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppColors.accent,
                                                ),
                                              ),
                                            )
                                          : const SizedBox(
                                              width: double.infinity,
                                            ),
                                    ),
                                    const SizedBox(height: 14),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.accent,
                                          foregroundColor: Colors.white,
                                          // Still reads as the main button
                                          // while waiting for the fields.
                                          disabledBackgroundColor: AppColors
                                              .accent
                                              .withValues(alpha: 0.35),
                                          disabledForegroundColor: Colors.white
                                              .withValues(alpha: 0.75),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        onPressed: canPress ? _submit : null,
                                        child: state.loading
                                            ? const SizedBox(
                                                height: 22,
                                                width: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              )
                                            : Text(
                                                l10n.getCode,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.accent,
                                          side: BorderSide(
                                            color: AppColors.accent.withValues(
                                              alpha: 0.6,
                                            ),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        onPressed: () {
                                          AuthSession.setSignedOut(false);
                                          Navigator.pushReplacementNamed(
                                            context,
                                            '/home',
                                          );
                                        },
                                        child: Text(
                                          l10n.continueAsGuest,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          _returningUser
                                              ? l10n.newHereQ
                                              : l10n.haveAccountQ,
                                          style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => _setReturningUser(
                                            !_returningUser,
                                          ),
                                          child: Text(
                                            _returningUser
                                                ? l10n.createAccountLink
                                                : l10n.signInLink,
                                            style: const TextStyle(
                                              color: AppColors.accent,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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
      ),
    );
  }

  Widget _darkField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required IconData icon,
    String? label,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextCapitalization textCapitalization = TextCapitalization.none,
    Iterable<String>? autofillHints,
    VoidCallback? onSubmitted,
    ValueChanged<String>? onChanged,
  }) {
    const fieldBg = AppColors.surface;
    const border = AppColors.border;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      autocorrect: false,
      onSubmitted: (_) => onSubmitted?.call(),
      style: const TextStyle(color: AppColors.text),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textMuted),
        prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
        // ✕ appears once something is typed.
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, v, __) => v.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).deleteButtonTooltip,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                ),
        ),
        filled: true,
        fillColor: fieldBg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 16,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: AppColors.accent, width: 1.5),
        ),
      ),
    );
  }
}

class _TermsConsentRow extends StatelessWidget {
  const _TermsConsentRow({
    required this.agreed,
    required this.onAgreedChanged,
    required this.onOpenTerms,
    required this.onOpenPrivacy,
  });

  final bool agreed;
  final ValueChanged<bool> onAgreedChanged;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPrivacy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(value: agreed, onChanged: (v) => onAgreedChanged(v ?? false)),
        const SizedBox(width: 6),
        Expanded(
          child: Wrap(
            children: [
              Text(
                l10n.iAccept,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
              ),
              GestureDetector(
                onTap: onOpenTerms,
                child: Text(
                  l10n.termsOfUse,
                  style: const TextStyle(
                    fontSize: 12.5,
                    decoration: TextDecoration.underline,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                l10n.andWord,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
              ),
              GestureDetector(
                onTap: onOpenPrivacy,
                child: Text(
                  l10n.privacyPolicy,
                  style: const TextStyle(
                    fontSize: 12.5,
                    decoration: TextDecoration.underline,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Text(
                '.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
