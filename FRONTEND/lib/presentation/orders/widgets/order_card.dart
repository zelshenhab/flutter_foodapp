import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_image.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_tabs.dart';

import '../models/order_item.dart';
import '../models/order_model.dart';
import 'order_again_button.dart';

/// Status colors from the existing palette.
/// "ready" is the one the customer must act on, so it gets the brand gold +
/// a pulsing dot; finished orders fade back to muted grey.
Color statusColor(String status) {
  switch (status) {
    case 'pending':
      return AppColors.textMuted;
    case 'preparing':
      return const Color(0xFFFFB74D);
    case 'ready':
      return AppColors.accent;
    case 'completed':
      return AppColors.success;
    case 'cancelled':
      return AppColors.error;
    default:
      return AppColors.textMuted;
  }
}

/// Status chip used on the order card and the details page.
class OrderStatusChip extends StatelessWidget {
  final String status;
  const OrderStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    final isReady = status == 'ready';
    final isDone = status == 'completed' || status == 'cancelled';

    return AnimatedContainer(
      duration: Motion.normal,
      curve: Motion.curve,
      padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 10, 2),
      decoration: BoxDecoration(
        color: isReady ? color.withValues(alpha: 0.12) : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isReady ? color.withValues(alpha: 0.6) : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseDot(color: color, size: 7, animate: isReady),
          const SizedBox(width: 2),
          Flexible(
            child: Text(
              context.l10n.statusText(status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isReady ? FontWeight.w700 : FontWeight.w500,
                color: isReady
                    ? color
                    : (isDone ? AppColors.textMuted : AppColors.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One order in the list: number, time, branch, what was ordered (photos),
/// progress while it's being made, total, and "order again" for past ones.
class OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback? onTap;

  const OrderCard({super.key, required this.order, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final radius = BorderRadius.circular(18);
    final isReady = order.status == 'ready';
    final cancelled = order.status == 'cancelled';
    final items = order.items;
    final summary = items.map((i) => '${i.quantity}× ${i.title}').join(', ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: PressableScale(
        enabled: onTap != null,
        pressedScale: 0.98,
        child: Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: isReady
                  ? AppColors.accent.withValues(alpha: 0.6)
                  : AppColors.border,
              width: isReady ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Number + status
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.orderNumber(order.id),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: OrderStatusChip(status: order.status)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // When + where
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatDayTime(order.createdAt),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                      if (order.addressText.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.storefront_rounded,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            order.addressText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (items.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _Thumbs(items: items),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.3,
                              color: cancelled
                                  ? AppColors.textMuted
                                  : AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (order.isActive) ...[
                    const SizedBox(height: 14),
                    _Progress(status: order.status),
                  ],
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 10),
                  // Total + action
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              money(order.total),
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: cancelled
                                    ? AppColors.textMuted
                                    : AppColors.text,
                                decoration: cancelled
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (order.discount > 0)
                              Text(
                                order.promoCode != null &&
                                        order.promoCode!.isNotEmpty
                                    ? '${money(order.discount, sign: '−')} · ${order.promoCode}'
                                    : money(order.discount, sign: '−'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (!order.isActive &&
                          items.isNotEmpty &&
                          AppTabs.cart != null)
                        OrderAgainButton(order: order, compact: true)
                      else if (onTap != null)
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Up to three overlapping product photos, then "+N".
class _Thumbs extends StatelessWidget {
  final List<OrderItem> items;
  const _Thumbs({required this.items});

  static const _size = 40.0;
  static const _step = 26.0;

  String? _imageFor(OrderItem i) {
    if (i.image != null && i.image!.isNotEmpty) return i.image;
    final menu = AppTabs.menu?.state.allItems ?? const [];
    for (final m in menu) {
      if (m.serverId == i.menuItemId) return m.image;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final shown = items.take(3).toList();
    final more = items.length - shown.length;
    final count = shown.length + (more > 0 ? 1 : 0);
    return SizedBox(
      width: _size + (count - 1) * _step,
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            PositionedDirectional(
              start: i * _step,
              child: _circle(
                child: AppImage(
                  _imageFor(shown[i]) ?? '',
                  width: _size,
                  height: _size,
                ),
              ),
            ),
          if (more > 0)
            PositionedDirectional(
              start: shown.length * _step,
              child: _circle(
                child: Container(
                  color: AppColors.surface,
                  alignment: Alignment.center,
                  child: Text(
                    '+$more',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _circle({required Widget child}) => Container(
    width: _size,
    height: _size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.card, width: 2),
    ),
    child: ClipOval(child: child),
  );
}

/// Received → Preparing → Ready, gold up to the current step.
class _Progress extends StatelessWidget {
  final String status;
  const _Progress({required this.status});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final step = switch (status) {
      'preparing' => 1,
      'ready' => 2,
      _ => 0,
    };
    final labels = [l10n.stepAccepted, l10n.stepPreparing, l10n.stepReady];

    Widget dot(int i) {
      final done = i <= step;
      final current = i == step;
      return AnimatedContainer(
        duration: Motion.normal,
        width: current ? 14 : 10,
        height: current ? 14 : 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppColors.accent : AppColors.surface,
          border: Border.all(
            color: done ? AppColors.accent : AppColors.border,
            width: 2,
          ),
          boxShadow: current
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.45),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
      );
    }

    Widget line(int i) => Expanded(
      child: AnimatedContainer(
        duration: Motion.normal,
        height: 3,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: i < step ? AppColors.accent : AppColors.border,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );

    return Column(
      children: [
        SizedBox(
          height: 16,
          child: Row(children: [dot(0), line(0), dot(1), line(1), dot(2)]),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: i == 0
                      ? TextAlign.start
                      : i == 1
                      ? TextAlign.center
                      : TextAlign.end,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: i == step ? FontWeight.w700 : FontWeight.w500,
                    color: i <= step ? AppColors.accent : AppColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
