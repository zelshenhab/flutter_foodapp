import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/utils/launchers.dart';
import 'package:flutter_foodapp/core/services/map_service.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_bloc.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_event.dart';
import 'package:flutter_foodapp/presentation/orders/models/order_model.dart';
import 'package:flutter_foodapp/presentation/orders/pages/order_details_page.dart';

import '../../../data/api/order_api_service.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';
import 'package:flutter_foodapp/core/rate_app.dart';

class PaymentSuccessPage extends StatefulWidget {
  final int orderId;
  final double total;

  const PaymentSuccessPage({
    super.key,
    required this.orderId,
    required this.total,
  });

  @override
  State<PaymentSuccessPage> createState() => _PaymentSuccessPageState();
}

class _PaymentSuccessPageState extends State<PaymentSuccessPage>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final AnimationController _confetti;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _confetti = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      _c.forward();
      HapticFeedback.mediumImpact();
    });
    // Gold confetti once the check is drawn, with a second light buzz.
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      _confetti.forward();
      HapticFeedback.lightImpact();
    });
    // After the celebration has played, maybe ask for a store rating
    // (3rd and 8th successful order only).
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) RateApp.onOrderPaid(widget.orderId);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _trackOrder() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final data = await OrderApiService().getOrderDetails(widget.orderId);
      final order = OrderModel.fromJson(data);
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => OrdersBloc()..add(OrdersStarted()),
            child: OrderDetailsPage(order: order),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _opening = false);
      AppToast.error(context, friendlyError(e));
    }
  }

  void _backToMenu() => Navigator.popUntil(context, (r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    // Staged reveal: check draws first, then texts, then buttons.
    Animation<double> stage(double from, double to) => CurvedAnimation(
      parent: _c,
      curve: Interval(from, to, curve: Motion.curve),
    );
    final textIn = stage(0.45, 0.8);
    final buttonsIn = stage(0.65, 1);

    Widget reveal(Animation<double> a, Widget child) => AnimatedBuilder(
      animation: a,
      child: child,
      builder: (_, child) => Opacity(
        opacity: a.value,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - a.value)),
          child: child,
        ),
      ),
    );

    return PopScope(
      // System back = go back to the menu, not to the payment webview.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToMenu();
      },
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              // Fills the screen on normal phones (spacers keep the layout airy)
              // and scrolls on small ones instead of overflowing.
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                        child: Column(
                          children: [
                            const Spacer(flex: 2),
                            _AnimatedCheck(progress: _c),
                            const SizedBox(height: 28),
                            reveal(
                              textIn,
                              Column(
                                children: [
                                  Text(
                                    l10n.paymentSuccess,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  // Big, easy-to-show order number.
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 18,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.card,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          l10n.orderNumber(widget.orderId),
                                          style: const TextStyle(
                                            fontSize: 30,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.accent,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        const Divider(),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Text(
                                              l10n.totalPaid,
                                              style: const TextStyle(
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              money(widget.total),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _PickupCard(orderId: widget.orderId),
                                  const SizedBox(height: 12),
                                  _EarnedPointsChip(total: widget.total),
                                ],
                              ),
                            ),
                            const Spacer(flex: 3),
                            reveal(
                              buttonsIn,
                              Column(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: _opening ? null : _trackOrder,
                                      icon: _opening
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.receipt_long_rounded,
                                            ),
                                      label: Text(l10n.trackOrder),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _backToMenu,
                                      icon: const Icon(
                                        Icons.restaurant_menu_rounded,
                                      ),
                                      label: Text(l10n.backToMenu),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Falls over everything, never blocks a tap.
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _confetti,
                    builder: (_, __) =>
                        _confetti.isAnimating ||
                            _confetti.value > 0 && _confetti.value < 1
                        ? CustomPaint(
                            painter: _ConfettiPainter(_confetti.value),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gold pieces falling and spinning, fading out near the end.
class _ConfettiPainter extends CustomPainter {
  final double t;
  _ConfettiPainter(this.t);

  // Same pieces every frame (fixed seed); only time moves them.
  static final List<_Piece> _pieces = () {
    final r = math.Random(7);
    return List.generate(
      46,
      (_) => _Piece(
        x: r.nextDouble(),
        delay: r.nextDouble() * 0.25,
        speed: 0.75 + r.nextDouble() * 0.5,
        drift: (r.nextDouble() - 0.5) * 0.18,
        spin: (r.nextDouble() - 0.5) * 14,
        w: 5 + r.nextDouble() * 5,
        h: 8 + r.nextDouble() * 6,
        round: r.nextDouble() < 0.3,
        shade: r.nextInt(3),
      ),
    );
  }();

  // Brand gold, its lighter tint and the darker gold of the logo gradient.
  static const _shades = [
    AppColors.accent,
    Color.fromARGB(255, 198, 167, 66),
    Color.fromARGB(255, 116, 94, 20),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _pieces) {
      final lt = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (lt <= 0) continue;
      final fall = Curves.easeIn.transform(lt) * p.speed;
      final y = -20 + fall * (size.height + 40);
      final x = (p.x + p.drift * math.sin(lt * math.pi * 2)) * size.width;
      final fade = lt > 0.75 ? (1 - lt) / 0.25 : 1.0;
      final paint = Paint()
        ..color = _shades[p.shade].withValues(alpha: fade.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * lt);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.w / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.w, height: p.h),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

class _Piece {
  final double x, delay, speed, drift, spin, w, h;
  final bool round;
  final int shade;
  const _Piece({
    required this.x,
    required this.delay,
    required this.speed,
    required this.drift,
    required this.spin,
    required this.w,
    required this.h,
    required this.round,
    required this.shade,
  });
}

/// Circle that draws itself, then a check mark, then a soft glow.
class _AnimatedCheck extends StatelessWidget {
  final Animation<double> progress;
  const _AnimatedCheck({required this.progress});

  @override
  Widget build(BuildContext context) {
    final circle = CurvedAnimation(
      parent: progress,
      curve: const Interval(0, 0.45, curve: Curves.easeOutCubic),
    );
    final check = CurvedAnimation(
      parent: progress,
      curve: const Interval(0.35, 0.7, curve: Curves.easeOutCubic),
    );
    final pop = CurvedAnimation(
      parent: progress,
      curve: const Interval(0.3, 0.75, curve: Curves.elasticOut),
    );

    return AnimatedBuilder(
      animation: progress,
      builder: (_, __) => Transform.scale(
        scale: 0.85 + 0.15 * pop.value,
        child: SizedBox(
          width: 112,
          height: 112,
          child: CustomPaint(
            painter: _CheckPainter(circle: circle.value, check: check.value),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double circle;
  final double check;

  _CheckPainter({required this.circle, required this.check});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 4;

    // soft filled background
    canvas.drawCircle(
      center,
      r,
      Paint()..color = AppColors.success.withValues(alpha: 0.12 * circle),
    );

    // circle stroke drawing itself
    final ring = Paint()
      ..color = AppColors.success
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi / 2,
      2 * math.pi * circle,
      false,
      ring,
    );

    if (check <= 0) return;

    // check mark path, drawn progressively
    final path = Path()
      ..moveTo(size.width * 0.30, size.height * 0.52)
      ..lineTo(size.width * 0.45, size.height * 0.66)
      ..lineTo(size.width * 0.71, size.height * 0.38);
    final metric = path.computeMetrics().first;
    final partial = metric.extractPath(0, metric.length * check);
    canvas.drawPath(
      partial,
      Paint()
        ..color = AppColors.success
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.circle != circle || old.check != check;
}

/// One clear block under the order number: when it's ready, where to pick
/// it up (with the map / call buttons) and what to say at the counter.
class _PickupCard extends StatelessWidget {
  final int orderId;
  const _PickupCard({required this.orderId});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final minutes = context.select<AppConfigCubit, int>(
      (c) => c.state.prepMinutes,
    );
    RestaurantBranch? branch;
    try {
      branch = context.watch<BranchCubit>().state;
    } on ProviderNotFoundException {
      branch = null;
    }
    final ready = minutes <= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ready ? Icons.check_circle_rounded : Icons.schedule_rounded,
                size: 20,
                color: ready ? AppColors.success : AppColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ready ? l10n.readyNow : l10n.readyInMinutes(minutes),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          if (branch != null) ...[
            const SizedBox(height: 12),
            Container(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    size: 20,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        branch.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        branch.street,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                if (branch.phone != null) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: l10n.callBranch,
                    onPressed: () => openTel(branch!.phone!),
                    icon: const Icon(
                      Icons.call_outlined,
                      color: AppColors.accent,
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => openMapQuery(branch!.mapQuery),
                icon: const Icon(Icons.near_me_outlined, size: 18),
                label: Text(
                  l10n.openInMaps,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            l10n.showOrderAtCounter(orderId),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// "+15 points added to your balance", popping in after the check mark.
class _EarnedPointsChip extends StatelessWidget {
  final double total;
  const _EarnedPointsChip({required this.total});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: LoyaltyRules.pointsPerThousand(),
      builder: (context, snap) {
        final points = snap.hasData
            ? LoyaltyRules.earned(total, snap.data!)
            : 0;
        if (points <= 0) return const SizedBox.shrink();
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.stars_rounded,
                  size: 18,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 6),
                Flexible(
                  // "+0 … +125" counts up.
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: points.toDouble()),
                    duration: const Duration(milliseconds: 1100),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Text(
                      context.l10n.earnedPointsAfterPay(v.round()),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
