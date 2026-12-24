// lib/presentation/cart/widgets/loyalty_card.dart
//
// Simplified loyalty card: same rules as before (min 100 points, max 30% of
// the order after promo), but styled like the rest of the cart — dark card,
// one gold accent — so it doesn't pull attention away from the products.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_sheet.dart';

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
        final canRedeem =
            available >= _minRedeem &&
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
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: available.toDouble()),
                          duration: Motion.slow,
                          builder: (_, v, __) => Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${v.round()}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text: ' ${l10n.points}',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: SafeSwitcher(
                      duration: Motion.normal,
                      child: hasApplied
                          ? _AppliedBadge(
                              key: const ValueKey('applied'),
                              label: l10n.used,
                            )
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
                              child: Text(
                                l10n.usePoints,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('none')),
                    ),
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
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.max30Percent,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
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
                                '${l10n.pointsRedeemed(applied)} · ${money(state.pointsDiscount, sign: '−')}',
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
                                context.read<CartBloc>().add(
                                  const CartPointsRemoved(),
                                );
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
    HapticFeedback.selectionClick();

    void pick(BuildContext sheet, int p) {
      HapticFeedback.selectionClick();
      Navigator.pop(sheet);
      cartBloc.add(CartPointsApplied(p));
    }

    showAppSheet<void>(
      context,
      icon: Icons.stars_rounded,
      title: l10n.usePointsTitle,
      subtitle:
          '${l10n.availablePointsLabel}: $maxPoints · ${l10n.pointEqualsRuble}',
      children: (sheet) => [
        for (final p in presets)
          SheetOption(
            selected: false,
            onTap: () => pick(sheet, p),
            leading: const _PointsCoin(),
            body: _PointsOptionBody(title: '$p ${l10n.pointsShort}', amount: p),
          ),
        SheetOption(
          selected: false,
          onTap: () => pick(sheet, maxPoints),
          leading: const _PointsCoin(all: true),
          body: _PointsOptionBody(
            title: l10n.allPoints(maxPoints),
            amount: maxPoints,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.maxRedeemHint(maxPoints),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Round gold coin in front of each redeem choice; the "all" one is filled.
class _PointsCoin extends StatelessWidget {
  final bool all;
  const _PointsCoin({this.all = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: all
            ? AppColors.accent
            : AppColors.accent.withValues(alpha: 0.12),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
      ),
      child: Icon(
        all ? Icons.auto_awesome_rounded : Icons.stars_rounded,
        size: 20,
        color: all ? AppColors.background : AppColors.accent,
      ),
    );
  }
}

class _PointsOptionBody extends StatelessWidget {
  final String title;
  final int amount;
  const _PointsOptionBody({required this.title, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        const SizedBox(height: 2),
        Text(
          money(amount, sign: '−'),
          style: const TextStyle(
            color: AppColors.success,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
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
