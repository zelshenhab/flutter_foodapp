import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_event.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_tabs.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/common/widgets/list_skeleton.dart';
import 'package:flutter_foodapp/presentation/common/widgets/status_view.dart';

import '../models/promo.dart';
import '../bloc/promos_bloc.dart';
import '../bloc/promos_event.dart';
import '../bloc/promos_state.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import '../../common/widgets/gold_refresh.dart';

class PromotionsPage extends StatelessWidget {
  /// For tests: a ready bloc instead of one that loads from the server.
  final PromosBloc? debugBloc;

  const PromotionsPage({super.key, this.debugBloc});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) => debugBloc ?? (PromosBloc()..add(PromosStarted())),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.promosTitle)),
        body: BlocBuilder<PromosBloc, PromosState>(
          builder: (context, state) {
            if (state.loading && state.promos.isEmpty) {
              return const CardListSkeleton(count: 4);
            }
            if (state.error != null) {
              return StatusView.error(
                message: state.error!,
                actionLabel: l10n.retry,
                onAction: () => context.read<PromosBloc>().add(PromosStarted()),
              );
            }
            if (state.promos.isEmpty) {
              return const _NoPromosView();
            }

            return GoldRefresh(
              onRefresh: () async {
                context.read<PromosBloc>().add(PromosRefreshed());
              },
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: state.promos.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (_, i) => _PromoCard(p: state.promos[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  final Promo p;
  const _PromoCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const color = AppColors.card;
    const border = AppColors.border;

    String subtitle() {
      final typeText = p.type == PromoType.percent
          ? '${p.amount.toStringAsFixed(0)}%'
          : money(p.amount);
      final until = p.validTo == null
          ? ''
          : l10n.validUntil(
              '${p.validTo!.day}.${p.validTo!.month}.${p.validTo!.year}',
            );
      return '$typeText$until';
    }

    return Card(
      color: color,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              p.description,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        p.code,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      subtitle(),
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l10n.copy,
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: p.code));
                        if (context.mounted) {
                          AppToast.success(context, l10n.codeCopied(p.code));
                        }
                      },
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Flexible(
                      child: ElevatedButton.icon(
                        onPressed: () => _usePromo(context, p.code),
                        icon: const Icon(
                          Icons.shopping_cart_outlined,
                          size: 18,
                        ),
                        label: Text(
                          l10n.usePromo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Applies the code to the cart and opens it. With an empty cart (or as a
/// guest) there is nothing to apply it to yet, so the code is copied instead.
Future<void> _usePromo(BuildContext context, String code) async {
  final l10n = context.l10n;
  final cart = AppTabs.cart;
  if (cart == null || cart.state.items.isEmpty) {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) AppToast.info(context, l10n.promoAddItemsFirst(code));
    return;
  }
  cart.add(CartPromoApplied(code));
  Navigator.of(context).popUntil((r) => r.isFirst);
  AppTabs.go(1);
}

class _NoPromosView extends StatelessWidget {
  const _NoPromosView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.10),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.30),
                  ),
                ),
                child: const Icon(
                  Icons.local_offer_outlined,
                  size: 54,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.noPromos,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noPromosSub,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                AppTabs.go(0);
              },
              icon: const Icon(Icons.restaurant_menu_rounded),
              label: Text(l10n.browseMenu),
            ),
          ],
        ),
      ),
    );
  }
}
