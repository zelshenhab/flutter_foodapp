import 'package:flutter_foodapp/presentation/support/pages/support_page.dart';
import 'package:flutter/material.dart';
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
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.error.withValues(alpha: .12),
                ),
                child: const Icon(
                  Icons.error_outline,
                  size: 42,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.paymentDeclined,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                reason ?? l10n.tryAgain,
                textAlign: TextAlign.center,
                style: const TextStyle(color: hint),
              ),
              const SizedBox(height: 16),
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
