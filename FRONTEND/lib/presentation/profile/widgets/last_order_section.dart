import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

import '../../common/widgets/animations.dart';
import '../../common/widgets/safe_switcher.dart';
import '../../orders/bloc/orders_bloc.dart';
import '../../orders/bloc/orders_event.dart';
import '../../orders/bloc/orders_state.dart';
import '../../orders/pages/order_details_page.dart';
import '../../orders/pages/orders_page.dart';
import '../../orders/widgets/order_card.dart';

/// "Last order" on the profile: the newest order as a card (status, items,
/// total, "Order again"), with a link to all orders. Hidden until there is
/// an order, and on errors (the full orders screen shows those).
class LastOrderSection extends StatelessWidget {
  const LastOrderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrdersBloc, OrdersState>(
      builder: (context, state) {
        final last = state.orders.isEmpty ? null : state.orders.first;
        final bloc = context.read<OrdersBloc>();
        void refresh(_) {
          if (!bloc.isClosed) bloc.add(OrdersRefreshed());
        }

        return SafeSwitcher(
          duration: Motion.normal,
          child: last == null
              ? const SizedBox(width: double.infinity, key: ValueKey('none'))
              : Column(
                  key: const ValueKey('last'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Title(
                      onAll: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const OrdersPage()),
                      ).then(refresh),
                    ),
                    OrderCard(
                      order: last,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BlocProvider.value(
                            value: bloc,
                            child: OrderDetailsPage(order: last),
                          ),
                        ),
                      ).then(refresh),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  final VoidCallback onAll;
  const _Title({required this.onAll});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 8, 0),
      child: Row(
        children: [
          const Icon(Icons.history_rounded, size: 20, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.lastOrder,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          Flexible(
            child: TextButton(
              onPressed: onAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 36),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                l10n.allOrders,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
