import 'package:flutter_foodapp/presentation/common/widgets/app_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';
import '../models/cart_item.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

class CartItemTile extends StatelessWidget {
  final CartItem cartItem;
  const CartItemTile({super.key, required this.cartItem});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final item = cartItem.item;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AppImage(
              item.image,
              width: 56,
              height: 56,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${money(item.price)} × ${cartItem.qty}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              _qtyBtn(
                icon: Icons.remove,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.read<CartBloc>().add(CartItemQtyDecreased(item.id));
                },
                bg: AppColors.surface,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: SafeSwitcher(
                  duration: Motion.fast,
                  transitionBuilder: (child, anim) => SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.4),
                      end: Offset.zero,
                    ).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Text(
                    '${cartItem.qty}',
                    key: ValueKey(cartItem.qty),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              _qtyBtn(
                icon: Icons.add,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.read<CartBloc>().add(CartItemQtyIncreased(item.id));
                },
                bg: accent,
                iconColor: Colors.white,
              ),
            ],
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: cartItem.subtotal.toDouble()),
                duration: Motion.slow,
                curve: Motion.curve,
                builder: (_, v, __) => Text(
                  money(v),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: context.l10n.delete,
                onPressed: () =>
                    context.read<CartBloc>().add(CartItemRemoved(item.id)),
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn({
    required IconData icon,
    required VoidCallback onTap,
    Color bg = AppColors.accent,
    Color iconColor = Colors.white,
  }) {
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.85,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
    );
  }
}
