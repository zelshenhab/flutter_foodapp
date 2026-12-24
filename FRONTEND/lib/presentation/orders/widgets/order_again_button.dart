import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_event.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_tabs.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';

import '../models/order_model.dart';

/// "Order again": puts the items of a past order back in the cart (at
/// today's prices), skips anything no longer on the menu or unavailable
/// right now, then opens the cart.
class OrderAgainButton extends StatefulWidget {
  final OrderModel order;

  /// Small outlined version for the order list.
  final bool compact;

  const OrderAgainButton({
    super.key,
    required this.order,
    this.compact = false,
  });

  @override
  State<OrderAgainButton> createState() => _OrderAgainButtonState();
}

class _OrderAgainButtonState extends State<OrderAgainButton> {
  bool _busy = false;

  Future<void> _run() async {
    final cart = AppTabs.cart;
    final menu = AppTabs.menu;
    if (cart == null || menu == null || _busy) return;
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);

    final byId = {
      for (final m in menu.state.allItems)
        if (m.serverId != null) m.serverId!: m,
    };
    final missing = <String>[];
    var added = 0;
    try {
      for (final line in widget.order.items) {
        final m = byId[line.menuItemId];
        if (m == null || m.soldOut) {
          missing.add(line.title);
          continue;
        }
        await cart.repo.addItem(
          itemId: line.menuItemId,
          quantity: line.quantity,
        );
        added++;
      }
    } catch (e) {
      if (mounted) AppToast.error(context, friendlyError(e));
    } finally {
      cart.add(const CartRefreshed());
      if (mounted) setState(() => _busy = false);
    }

    if (!mounted) return;
    final l10n = context.l10n;
    if (added == 0) {
      if (missing.isNotEmpty) AppToast.info(context, l10n.orderAgainNone);
      return;
    }
    if (missing.isEmpty) {
      AppToast.success(context, l10n.orderAgainDone);
    } else {
      AppToast.info(context, l10n.orderAgainPartial(missing.join(', ')));
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
    AppTabs.go(1);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return SizedBox(
        height: 38,
        child: OutlinedButton.icon(
          onPressed: _busy ? null : _run,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.accent,
            side: BorderSide(color: AppColors.accent.withValues(alpha: 0.6)),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            minimumSize: const Size(0, 38),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.replay_rounded, size: 18),
          label: Text(
            context.l10n.orderAgain,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _busy ? null : _run,
        icon: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.replay_rounded),
        label: Text(
          context.l10n.orderAgain,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
