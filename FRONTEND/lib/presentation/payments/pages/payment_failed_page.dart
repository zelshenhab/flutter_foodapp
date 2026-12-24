import 'dart:math' as math;

import 'package:flutter_foodapp/presentation/support/pages/support_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class PaymentFailedPage extends StatelessWidget {
  final String? reason;

  const PaymentFailedPage({super.key, this.reason});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const text = AppColors.text;
    const hint = AppColors.textMuted;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.paymentError)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _ErrorBadge(),
              const SizedBox(height: 16),
              Text(
                l10n.paymentDeclined,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tryAgain,
                textAlign: TextAlign.center,
                style: const TextStyle(color: hint, height: 1.4),
              ),
              // What the bank / server said, when it said something.
              if (reason != null && reason!.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          reason!,
                          style: const TextStyle(
                            color: text,
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 20,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.paymentMoneySafe,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // The cart is untouched on failure, so going back lets the
              // customer pay again straight away.
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retryPayment),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.support_agent_rounded),
                  label: Text(l10n.contactSupport),
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const SupportPage()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Red medallion that pops in and gives one short "no" shake.
class _ErrorBadge extends StatelessWidget {
  const _ErrorBadge();

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.error.withValues(alpha: 0.22),
            AppColors.error.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppColors.error.withValues(alpha: 0.18),
            blurRadius: 32,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Icon(Icons.close_rounded, size: 50, color: AppColors.error),
    );
    if (MediaQuery.disableAnimationsOf(context)) return badge;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (_, v, child) {
        final pop = Curves.easeOutBack.transform((v / 0.5).clamp(0.0, 1.0));
        final shakeT = ((v - 0.45) / 0.55).clamp(0.0, 1.0);
        final shake = math.sin(shakeT * math.pi * 4) * 8 * (1 - shakeT);
        return Transform.translate(
          offset: Offset(shake, 0),
          child: Transform.scale(scale: 0.6 + 0.4 * pop, child: child),
        );
      },
      child: badge,
    );
  }
}
