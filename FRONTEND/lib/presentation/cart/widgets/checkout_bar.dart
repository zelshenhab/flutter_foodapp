import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/login_required_dialog.dart';

import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';

import '../bloc/cart_bloc.dart';
import '../bloc/cart_state.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

class CheckoutBar extends StatelessWidget {
  final VoidCallback onCheckout;
  final bool pickup;

  const CheckoutBar({super.key, required this.onCheckout, this.pickup = true});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final branch = context.watch<BranchCubit>().state;
    final closed = !branch.openNow;
    final label = closed
        ? l10n.closedCheckout(branch.opensAt)
        : pickup
        ? l10n.checkoutPickup
        : l10n.checkoutOrder;

    return Container(
      // Respect the iPhone home indicator / Android gesture bar.
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.paddingOf(context).bottom.clamp(6, 34),
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: BlocSelector<CartBloc, CartState, _CheckoutViewModel>(
          selector: (state) => _CheckoutViewModel(
            isEmpty: state.items.isEmpty,
            isLoading: state.loading,
            total: state.grandTotal,
          ),
          builder: (context, vm) {
            return PressableScale(
              enabled: !(vm.isEmpty || vm.isLoading || closed),
              pressedScale: 0.97,
              child: ElevatedButton(
                onPressed: (vm.isEmpty || vm.isLoading || closed)
                    ? null
                    : () async {
                        if (!await AuthSession.isLoggedIn()) {
                          if (!context.mounted) return;
                          await showLoginRequiredDialog(
                            context,
                            message: context.l10n.loginRequiredCheckout,
                          );
                          return;
                        }

                        onCheckout();
                      },
                child: SafeSwitcher(
                  duration: Motion.normal,
                  child: vm.isLoading
                      ? const SizedBox(
                          key: ValueKey('loading'),
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          key: const ValueKey('label'),
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!vm.isEmpty && !closed) ...[
                              const SizedBox(width: 12),
                              // Total counts up/down smoothly when it changes.
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(end: vm.total),
                                duration: Motion.slow,
                                curve: Motion.curve,
                                builder: (_, v, __) => Text(
                                  money(v),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CheckoutViewModel {
  final bool isEmpty;
  final bool isLoading;
  final double total;

  const _CheckoutViewModel({
    required this.isEmpty,
    required this.isLoading,
    required this.total,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _CheckoutViewModel &&
          isEmpty == other.isEmpty &&
          isLoading == other.isLoading &&
          total == other.total;

  @override
  int get hashCode => Object.hash(isEmpty, isLoading, total);
}
