import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

/// Sign-out confirmation: shows which account is signed out and reassures
/// that orders and points stay. Returns true when the customer confirmed.
Future<bool> confirmLogout(
  BuildContext context, {
  String? name,
  String? email,
}) {
  HapticFeedback.selectionClick();
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => LogoutDialog(name: name, email: email),
    transitionBuilder: (_, a, __, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.92,
          end: 1.0,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
        child: child,
      ),
    ),
  ).then((v) => v == true);
}

class LogoutDialog extends StatelessWidget {
  final String? name;
  final String? email;

  const LogoutDialog({super.key, this.name, this.email});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shownName = (name ?? '').trim();
    final shownEmail = (email ?? '').trim();
    final hasAccount = shownName.isNotEmpty || shownEmail.isNotEmpty;
    final initial = (shownName.isNotEmpty ? shownName : shownEmail).characters
        .take(1)
        .toString()
        .toUpperCase();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.25),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [
                  AppColors.accent.withValues(alpha: 0.10),
                  AppColors.card,
                ],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutBack,
                    builder: (_, t, child) => Transform.translate(
                      // The arrow slides out of the door once.
                      offset: Offset(
                        (1 - t) *
                            -8 *
                            (Directionality.of(context) == TextDirection.rtl
                                ? -1
                                : 1),
                        0,
                      ),
                      child: child,
                    ),
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent.withValues(alpha: 0.14),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        size: 32,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  l10n.logoutTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.logoutBody,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
                if (hasAccount) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.accent,
                          ),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: AppColors.background,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (shownName.isNotEmpty)
                                Text(
                                  shownName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              if (shownEmail.isNotEmpty)
                                Text(
                                  shownEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.logoutKeepNote,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.logout_rounded, size: 20),
                    label: Text(
                      l10n.logout,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.text,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: Text(l10n.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
