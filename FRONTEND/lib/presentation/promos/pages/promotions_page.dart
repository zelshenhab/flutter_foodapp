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
                padding: const EdgeInsets.only(top: 4, bottom: 24),
                itemCount: state.promos.length + 1,
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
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
                              l10n.promoTapToCopy,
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
                  return FadeSlideIn(
                    index: i - 1,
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

/// A promo as a coupon: gold stub with the discount, a perforated edge, then
/// the details, the code (tap to copy) and "Use".
class _PromoCard extends StatelessWidget {
  final Promo p;
  const _PromoCard({required this.p});

  static const _stubWidth = 92.0;
  static const _notch = 9.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final percent = p.type == PromoType.percent;
    final value = percent ? '${p.amount.toStringAsFixed(0)}%' : money(p.amount);
    final now = DateTime.now();
    final endsSoon = p.validTo != null && p.validTo!.difference(now).inDays < 3;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ClipPath(
        clipper: _TicketClipper(
          stubWidth: _stubWidth,
          notch: _notch,
          rtl: Directionality.of(context) == TextDirection.rtl,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            children: [
              // Gold stub with the discount, as tall as the card.
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: _stubWidth,
                child:
                    // Gold stub with the discount.
                    Container(
                      width: _stubWidth,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 14,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.fromARGB(255, 198, 167, 66),
                            AppColors.accent,
                            Color.fromARGB(255, 116, 94, 20),
                          ],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            percent
                                ? Icons.percent_rounded
                                : Icons.local_offer_rounded,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: 18,
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '−$value',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.promoOffLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
              ),
              const PositionedDirectional(
                start: _stubWidth,
                top: 0,
                bottom: 0,
                child: _Perforation(),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 120),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: _stubWidth + 1,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      12,
                      12,
                      12,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (endsSoon) ...[
                          _Tag(
                            icon: Icons.schedule_rounded,
                            text: l10n.promoEndsSoon,
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 6),
                        ],
                        Text(
                          p.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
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
                        if (p.minSubtotal > 0 || p.validTo != null) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (p.minSubtotal > 0)
                                _Tag(
                                  icon: Icons.shopping_basket_outlined,
                                  text: l10n.promoMinOrder(
                                    money(p.minSubtotal),
                                  ),
                                ),
                              if (p.validTo != null)
                                _Tag(
                                  icon: Icons.event_rounded,
                                  text: l10n.promoUntil(formatDate(p.validTo!)),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        // Side by side when there's room, stacked on
                        // narrow phones / large text.
                        LayoutBuilder(
                          builder: (context, c) {
                            final use = SizedBox(
                              height: 40,
                              child: ElevatedButton(
                                onPressed: () => _usePromo(context, p.code),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  l10n.usePromo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            );
                            final roomy =
                                c.maxWidth >= 250 &&
                                MediaQuery.textScalerOf(context).scale(14) <=
                                    15.5;
                            if (roomy) {
                              return Row(
                                children: [
                                  Expanded(child: _CodeBox(code: p.code)),
                                  const SizedBox(width: 8),
                                  use,
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _CodeBox(code: p.code),
                                const SizedBox(height: 8),
                                use,
                              ],
                            );
                          },
                        ),
                      ],
                    ),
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

/// Dashed code box: tap anywhere on it to copy.
class _CodeBox extends StatelessWidget {
  final String code;
  const _CodeBox({required this.code});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: '${l10n.copy} $code',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          HapticFeedback.selectionClick();
          await Clipboard.setData(ClipboardData(text: code));
          if (context.mounted) {
            AppToast.success(context, l10n.codeCopied(code));
          }
        },
        child: CustomPaint(
          painter: const _DashedBorderPainter(),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  // Long codes shrink a little instead of being cut off.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      code,
                      maxLines: 1,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.copy_rounded,
                  size: 17,
                  color: AppColors.accent,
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
  final IconData icon;
  final String text;
  final Color color;

  const _Tag({
    required this.icon,
    required this.text,
    this.color = AppColors.textMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical dashed line between the stub and the details.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 1, child: CustomPaint(painter: _DashPainter()));
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.2;
    const dash = 5.0, gap = 4.0;
    for (var y = 12.0; y < size.height - 12; y += dash + gap) {
      canvas.drawLine(Offset(0.5, y), Offset(0.5, y + dash), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.6),
      const Radius.circular(10),
    );
    final paint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => false;
}

/// Rounded card with two half-circle notches where the stub meets the body,
/// like a torn-off ticket. Mirrors itself for right-to-left languages.
class _TicketClipper extends CustomClipper<Path> {
  final double stubWidth;
  final double notch;
  final bool rtl;

  const _TicketClipper({
    required this.stubWidth,
    required this.notch,
    this.rtl = false,
  });

  @override
  Path getClip(Size size) {
    final x = rtl ? size.width - stubWidth : stubWidth;
    final card = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      );
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(x, 0), radius: notch))
      ..addOval(Rect.fromCircle(center: Offset(x, size.height), radius: notch));
    return Path.combine(PathOperation.difference, card, holes);
  }

  @override
  bool shouldReclip(_TicketClipper old) =>
      old.stubWidth != stubWidth || old.notch != notch || old.rtl != rtl;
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
