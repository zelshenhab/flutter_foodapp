import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import '../models/order_model.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';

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
          Text(
            context.l10n.statusText(status),
            style: TextStyle(
              fontSize: 12,
              fontWeight: isReady ? FontWeight.w700 : FontWeight.w500,
              color: isReady
                  ? color
                  : (isDone ? AppColors.textMuted : AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback? onTap;

  const OrderCard({super.key, required this.order, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final radius = BorderRadius.circular(14);
    final isReady = order.status == 'ready';

    // Material + InkWell inside the rounded shape → the ripple stays clipped
    // to the card corners.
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
                  ? AppColors.accent.withValues(alpha: 0.5)
                  : AppColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.orderNumber(order.id),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatDateTime(order.createdAt),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      OrderStatusChip(status: order.status),
                      const Spacer(),
                      Text(
                        order.paymentMethod.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (order.addressText.isNotEmpty)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            order.addressText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  if (order.promoCode != null && order.promoCode!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l10n.promoCodeLabel(order.promoCode!),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.sumLabel(money(order.subtotal)),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              l10n.discountLabel(money(order.discount)),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              l10n.serviceLabel(money(order.deliveryFee)),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        money(order.total),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.text,
                        ),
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
