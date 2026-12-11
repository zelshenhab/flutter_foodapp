// lib/presentation/cart/widgets/loyalty_card.dart
//
// Simplified loyalty card: same rules as before (min 100 points, max 30% of
// the order after promo), but styled like the rest of the cart — dark card,
// one gold accent — so it doesn't pull attention away from the products.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';

import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';
import '../bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

const _minRedeem = 100;
const _maxShare = 0.3;

class LoyaltyCard extends StatelessWidget {
  const LoyaltyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final available = state.availablePoints ?? 0;
        if (available == 0) return const SizedBox.shrink();

        final applied = state.appliedPoints ?? 0;
        final hasApplied = applied > 0;

        final remainingTotal = state.subtotal - state.discount;
        final maxByOrder = (remainingTotal * _maxShare).floor();
        final usable = available > maxByOrder ? maxByOrder : available;
        final canRedeem = available >= _minRedeem &&
            usable >= _minRedeem &&
            !hasApplied &&
            remainingTotal > 0;

        return AnimatedContainer(
          duration: Motion.normal,
          curve: Motion.curve,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasApplied
                  ? AppColors.success.withValues(alpha: 0.5)
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.stars_rounded,
                      color: AppColors.accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.loyaltyAccount,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: available.toDouble()),
                              duration: Motion.slow,
                              builder: (_, v, __) => Text(
                                '${v.round()}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.points,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SafeSwitcher(
                    duration: Motion.normal,
                    child: hasApplied
                        ? _AppliedBadge(key: const ValueKey('applied'), label: l10n.used)
                        : canRedeem
                            ? OutlinedButton(
                                key: const ValueKey('use'),
                                onPressed: () =>
                                    _showRedeemSheet(context, usable),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                ),
                                child: Text(l10n.usePoints),
                              )
                            : const SizedBox.shrink(key: ValueKey('none')),
                  ),
                ],
              ),

              // Not applied yet: show how much can be used.
              if (!hasApplied) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      end: available == 0 ? 0 : usable / available,
                    ),
                    duration: Motion.slow,
                    curve: Motion.curve,
                    builder: (_, v, __) => LinearProgressIndicator(
                      value: v.clamp(0.0, 1.0),
                      minHeight: 5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l10n.maxToRedeem}: ${l10n.pointsCount(usable < 0 ? 0 : usable)}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      l10n.max30Percent,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],

              // Applied: discount line + remove.
              AnimatedSize(
                duration: Motion.normal,
                curve: Motion.curve,
                child: hasApplied
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.success,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${l10n.pointsRedeemed(applied)} · −${money(state.pointsDiscount)}',
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.cancel,
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                context
                                    .read<CartBloc>()
                                    .add(const CartPointsRemoved());
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRedeemSheet(BuildContext context, int maxPoints) {
    final cartBloc = context.read<CartBloc>();
    final l10n = context.l10n;
    final presets = [100, 200, 300, 500].where((p) => p < maxPoints).toList();

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.usePointsTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${l10n.availablePointsLabel}: $maxPoints · ${l10n.pointEqualsRuble}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.chooseRedeemAmount,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final p in presets)
                    _PointsOption(
                      label: '$p',
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        cartBloc.add(CartPointsApplied(p));
                      },
                    ),
                  _PointsOption(
                    label: l10n.allPoints(maxPoints),
                    highlighted: true,
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      cartBloc.add(CartPointsApplied(maxPoints));
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l10n.maxRedeemHint(maxPoints),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppliedBadge extends StatelessWidget {
  final String label;
  const _AppliedBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.success,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _PointsOption extends StatelessWidget {
  final String label;
  final bool highlighted;
  final VoidCallback onTap;

  const _PointsOption({
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        constraints: const BoxConstraints(minWidth: 76, minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: highlighted ? AppColors.accent : AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highlighted ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: highlighted ? Colors.white : AppColors.text,
          ),
        ),
      ),
    );
  }
}
