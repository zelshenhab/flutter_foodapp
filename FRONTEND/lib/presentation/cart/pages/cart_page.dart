import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/common/widgets/status_view.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/login_required_dialog.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/loyalty_card.dart';
import 'package:flutter_foodapp/presentation/common/widgets/branch_selector.dart';
import 'package:flutter_foodapp/presentation/payments/pages/online_payment_page.dart';

import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';
import '../bloc/cart_state.dart';

import '../widgets/restaurant_header.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/payment_method_selector.dart';
import '../widgets/summary_panel.dart';
import '../widgets/checkout_bar.dart';
import '../widgets/promo_field.dart';
import '../widgets/suggestions_strip.dart';
import '../widgets/earn_points_hint.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_tabs.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      context.read<CartBloc>().add(const CartStarted());
    }
  }

  @override
  Widget build(BuildContext context) {
    return const _CartScaffold();
  }
}

class _CartScaffold extends StatelessWidget {
  const _CartScaffold();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final branch = context.watch<BranchCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cart)),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, state) {
          if (state.loading && state.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.isEmpty && state.error != null) {
            return RefreshableStatus(
              onRefresh: () async =>
                  context.read<CartBloc>().add(const CartRefreshed()),
              child: StatusView.error(
                message: state.error!,
                actionLabel: l10n.retry,
                onAction: () =>
                    context.read<CartBloc>().add(const CartRefreshed()),
              ),
            );
          }

          if (state.isEmpty) {
            return const _EmptyCartBody();
          }

          return ListView(
            children: [
              RestaurantHeader(
                showName: true,
                showPickupBadge: true,
                pickupAddress: branch.fullAddress,
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 0),
                child: BranchSelectorTile(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (final (i, ci) in state.items.indexed)
                      FadeSlideIn(
                        key: ValueKey('cart-${ci.item.id}'),
                        index: i,
                        child: Dismissible(
                          key: ValueKey(ci.item.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: AlignmentDirectional.centerEnd,
                            padding: const EdgeInsetsDirectional.only(end: 20),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              // Delete action uses the app's error red.
                              color: AppColors.error.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) {
                            final bloc = context.read<CartBloc>();
                            final removed = ci;
                            bloc.add(CartItemRemoved(removed.item.id));
                            // Swiped by mistake? Put it back with the same qty.
                            AppToast.withAction(
                              context,
                              l10n.removedItem(removed.item.name),
                              actionLabel: l10n.undo,
                              onAction: () => bloc.add(
                                CartItemAdded(
                                  removed.item,
                                  quantity: removed.qty,
                                ),
                              ),
                            );
                          },
                          child: CartItemTile(cartItem: ci),
                        ),
                      ),
                  ],
                ),
              ),
              SuggestionsStrip(title: l10n.youMayLike),
              const SizedBox(height: 8),
              const PromoField(),
              const LoyaltyCard(),
              const PaymentMethodSelector(),
              const EarnPointsHint(),
              SummaryPanel(pickup: true, pickupAddress: branch.fullAddress),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
      bottomNavigationBar: CheckoutBar(
        onCheckout: () {
          final state = context.read<CartBloc>().state;
          final amount = state.grandTotal;
          final selected = context.read<BranchCubit>().state;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: context.read<CartBloc>(),
                child: OnlinePaymentPage(
                  amount: amount,
                  description: context.l10n.cartCheckoutDescription,
                  addressText: selected.fullAddress,
                  branchId: selected.id,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyCartBody extends StatefulWidget {
  const _EmptyCartBody();

  @override
  State<_EmptyCartBody> createState() => _EmptyCartBodyState();
}

class _EmptyCartBodyState extends State<_EmptyCartBody> {
  bool? _isGuest;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final loggedIn = await AuthSession.isLoggedIn();
    if (!mounted) return;
    setState(() => _isGuest = !loggedIn);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    if (_isGuest == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_isGuest == true) {
      return LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: StatusView(
              icon: Icons.shopping_bag_outlined,
              badgeIcon: Icons.lock_rounded,
              title: l10n.guestCartTitle,
              message: l10n.guestCartHint,
              actionLabel: l10n.signIn,
              actionIcon: Icons.login_rounded,
              onAction: () => openLogin(context),
              secondaryLabel: l10n.browseMenu,
              secondaryIcon: Icons.restaurant_menu_rounded,
              onSecondary: () => AppTabs.go(0),
            ),
          ),
        ),
      );
    }

    return const _EmptyCartView();
  }
}

/// Empty cart for a signed-in customer: a friendly picture, a way back to the
/// menu, and popular items to add straight from here.
class _EmptyCartView extends StatelessWidget {
  const _EmptyCartView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.only(top: 24, bottom: 24),
      children: [
        StatusView(
          icon: Icons.shopping_bag_outlined,
          title: l10n.cartEmptyTitle,
          message: l10n.cartEmptySub,
          actionLabel: l10n.browseMenu,
          actionIcon: Icons.restaurant_menu_rounded,
          onAction: () => AppTabs.go(0),
        ),
        const SizedBox(height: 4),
        SuggestionsStrip(title: l10n.popularPicks, forEmptyCart: true),
      ],
    );
  }
}
