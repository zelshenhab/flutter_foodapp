import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_event.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_tabs.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/common/widgets/list_skeleton.dart';
import 'package:flutter_foodapp/presentation/common/widgets/status_view.dart';

import '../models/promo.dart';
import '../bloc/promos_bloc.dart';
import '../bloc/promos_event.dart';
import '../bloc/promos_state.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';
import '../../common/widgets/gold_refresh.dart';

class PromotionsPage extends StatelessWidget {
  /// For tests: a ready bloc instead of one that loads from the server.
  final PromosBloc? debugBloc;

  const PromotionsPage({super.key, this.debugBloc});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) => debugBloc ?? (PromosBloc()..add(PromosStarted())),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.promosTitle)),
        body: BlocBuilder<PromosBloc, PromosState>(
          builder: (context, state) {
            if (state.loading && state.promos.isEmpty) {
              return const CardListSkeleton(count: 4);
            }
            if (state.error != null) {
              return StatusView.error(
                message: state.error!,
                actionLabel: l10n.retry,
                onAction: () => context.read<PromosBloc>().add(PromosStarted()),
              );
            }
            if (state.promos.isEmpty) {
              return const _NoPromosView();
            }

            return GoldRefresh(
              onRefresh: () async {
                context.read<PromosBloc>().add(PromosRefreshed());
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 4, bottom: 28),
                itemCount: state.promos.length + 1,
                itemBuilder: (_, i) {
                  if (i == 0) return const _CopyHint();
                  return FadeSlideIn(
                    index: i - 1,
                    offsetY: 22,
                    child: _PromoCard(p: state.promos[i - 1]),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CopyHint extends StatelessWidget {
  const _CopyHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
      child: Row(
        children: [
          const Icon(
            Icons.touch_app_outlined,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              context.l10n.promoTapToCopy,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoCard extends StatefulWidget {
  final Promo p;
  const _PromoCard({required this.p});

  @override
  State<_PromoCard> createState() => _PromoCardState();
}

class _PromoCardState extends State<_PromoCard> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    final l10n = context.l10n;
    final code = widget.p.code;
    await Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() => _copied = true);
    AppToast.success(context, l10n.codeCopied(code));
    _reset?.cancel();
    _reset = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = widget.p;
    final validTo = p.validTo;
    final endsSoon =
        validTo != null && validTo.difference(DateTime.now()).inDays < 3;

    final tags = <Widget>[
      if (endsSoon)
        _Tag(
          leading: const PulseDot(color: AppColors.accent, size: 7),
          text: l10n.promoEndsSoon,
          highlight: true,
        )
      else if (validTo != null)
        _Tag(
          leading: const Icon(
            Icons.event_outlined,
            size: 14,
            color: AppColors.textMuted,
          ),
          text: l10n.promoUntil(formatDate(validTo)),
        ),
      if (p.minSubtotal > 0)
        _Tag(
          leading: const Icon(
            Icons.shopping_bag_outlined,
            size: 14,
            color: AppColors.textMuted,
          ),
          text: l10n.promoMinOrder(money(p.minSubtotal)),
        ),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.18)),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            AppColors.accent.withValues(alpha: 0.10),
            Color.alphaBlend(
              AppColors.accent.withValues(alpha: 0.03),
              AppColors.card,
            ),
            AppColors.card,
          ],
          stops: const [0, 0.35, 0.75],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DiscountBadge(p: p),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      if (p.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          p.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: tags),
            ],
            const SizedBox(height: 14),
            Container(height: 1, color: AppColors.border),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _CodeField(
                    code: p.code,
                    copied: _copied,
                    onTap: _copy,
                    tooltip: l10n.copy,
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: PressableScale(
                    child: ElevatedButton(
                      onPressed: () => _usePromo(context, p.code),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        l10n.usePromo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Gold square with the discount: the number counts up once and a soft
/// shine passes over it when the card appears.
class _DiscountBadge extends StatefulWidget {
  final Promo p;
  const _DiscountBadge({required this.p});

  @override
  State<_DiscountBadge> createState() => _DiscountBadgeState();
}

class _DiscountBadgeState extends State<_DiscountBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _shine.forward();
    });
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final percent = p.type == PromoType.percent;
    const size = 68.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.accent,
                      Color.lerp(AppColors.accent, AppColors.background, 0.25)!,
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: p.amount),
                        duration: const Duration(milliseconds: 1100),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => Text(
                          percent ? '${v.round()}%' : money(v.roundToDouble()),
                          textDirection: TextDirection.ltr,
                          maxLines: 1,
                          style: const TextStyle(
                            color: AppColors.background,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.l10n.promoOffLabel.toUpperCase(),
                        maxLines: 1,
                        style: TextStyle(
                          color: AppColors.background.withValues(alpha: 0.75),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _shine,
                  builder: (_, __) {
                    final t = Curves.easeInOut.transform(_shine.value);
                    if (t == 0 || t == 1) return const SizedBox.shrink();
                    return Transform.translate(
                      offset: Offset((t * 2 - 1) * size * 1.4, 0),
                      child: Transform.rotate(
                        angle: math.pi / 8,
                        child: Center(
                          child: Container(
                            width: 18,
                            height: size * 2,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0),
                                  Colors.white.withValues(alpha: 0.45),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeField extends StatelessWidget {
  final String code;
  final bool copied;
  final VoidCallback onTap;
  final String tooltip;

  const _CodeField({
    required this.code,
    required this.copied,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final edge = copied
        ? AppColors.success.withValues(alpha: 0.6)
        : AppColors.accent.withValues(alpha: 0.35);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: Motion.normal,
            height: 46,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: edge),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  size: 18,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      code,
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SafeSwitcher(
                  duration: Motion.normal,
                  transitionBuilder: (child, a) =>
                      ScaleTransition(scale: a, child: child),
                  child: Icon(
                    copied ? Icons.check_circle_rounded : Icons.copy_rounded,
                    key: ValueKey(copied),
                    size: 19,
                    color: copied ? AppColors.success : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final Widget leading;
  final String text;
  final bool highlight;

  const _Tag({
    required this.leading,
    required this.text,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.accent.withValues(alpha: 0.12)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight
              ? AppColors.accent.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: highlight ? AppColors.accent : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Applies the code to the cart and opens it. With an empty cart (or as a
/// guest) there is nothing to apply it to yet, so the code is copied instead.
Future<void> _usePromo(BuildContext context, String code) async {
  final l10n = context.l10n;
  final cart = AppTabs.cart;
  if (cart == null || cart.state.items.isEmpty) {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) AppToast.info(context, l10n.promoAddItemsFirst(code));
    return;
  }
  cart.add(CartPromoApplied(code));
  Navigator.of(context).popUntil((r) => r.isFirst);
  AppTabs.go(1);
}

class _NoPromosView extends StatelessWidget {
  const _NoPromosView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.10),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.30),
                  ),
                ),
                child: const Icon(
                  Icons.local_offer_outlined,
                  size: 54,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.noPromos,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noPromosSub,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                AppTabs.go(0);
              },
              icon: const Icon(Icons.restaurant_menu_rounded),
              label: Text(l10n.browseMenu),
            ),
          ],
        ),
      ),
    );
  }
}
