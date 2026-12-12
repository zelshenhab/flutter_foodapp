import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_tabs.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

/// Gold bar over the bottom of the menu while the cart has something in it:
/// "3 items · 2 800 ₽ — View cart". Slides in with the first item, bumps
/// when more are added, hides while the keyboard is open.
class FloatingCartBar extends StatelessWidget {
  const FloatingCartBar({super.key});

  /// Space the menu keeps free under its last item while the bar shows.
  static const reservedHeight = 84.0;

  /// Items in the cart and their total, for the bar.
  static (int, num) summary(CartState s) {
    var count = 0;
    num sum = 0;
    for (final ci in s.items) {
      count += ci.qty;
      sum += ci.subtotal;
    }
    return (count, sum);
  }

  @override
  Widget build(BuildContext context) {
    final (count, total) = context.select<CartBloc, (int, num)>(
      (b) => summary(b.state),
    );
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final show = count > 0 && !keyboard;

    return IgnorePointer(
      ignoring: !show,
      child: AnimatedSlide(
        offset: show ? Offset.zero : const Offset(0, 1.6),
        duration: Motion.slow,
        curve: show ? Curves.easeOutBack : Curves.easeInCubic,
        child: AnimatedOpacity(
          opacity: show ? 1 : 0,
          duration: Motion.normal,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _Bar(count: count, total: total),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatefulWidget {
  final int count;
  final num total;
  const _Bar({required this.count, required this.total});

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> with SingleTickerProviderStateMixin {
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void didUpdateWidget(_Bar old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count && old.count > 0) _bump.forward(from: 0);
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnimatedBuilder(
      animation: _bump,
      builder: (_, child) {
        // Quick swell and back.
        final t = _bump.value;
        final s = 1 + 0.05 * (t < 0.4 ? t / 0.4 : (1 - t) / 0.6);
        return Transform.scale(scale: s, child: child);
      },
      child: Material(
        color: AppColors.accent,
        elevation: 8,
        shadowColor: Colors.black,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.selectionClick();
            AppTabs.go(1);
          },
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.shopping_bag_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SafeSwitcher(
                        duration: Motion.fast,
                        child: Text(
                          l10n.cartBarItems(widget.count),
                          key: ValueKey(widget.count),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        money(widget.total),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Shrinks a little rather than being cut on small phones.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      l10n.viewCart,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
