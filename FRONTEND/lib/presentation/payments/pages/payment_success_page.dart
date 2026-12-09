import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      _c.forward();
      HapticFeedback.mediumImpact();
    });
  }

  @override
  void dispose() {
    _c.dispose();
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
        body: SafeArea(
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
                          border: Border.all(color: AppColors.border),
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
                      const SizedBox(height: 16),
                      Text(
                        l10n.orderAcceptedHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          height: 1.4,
                        ),
                      ),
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
                              : const Icon(Icons.receipt_long_rounded),
                          label: Text(l10n.trackOrder),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _backToMenu,
                          icon: const Icon(Icons.restaurant_menu_rounded),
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
    );
  }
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
            painter: _CheckPainter(
              circle: circle.value,
              check: check.value,
            ),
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
