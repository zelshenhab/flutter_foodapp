import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';

import '../models/promo.dart';
import '../bloc/promos_bloc.dart';
import '../bloc/promos_event.dart';
import '../bloc/promos_state.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';

class PromotionsPage extends StatelessWidget {
  const PromotionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) => PromosBloc()..add(PromosStarted()),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.promosTitle)),
        body: BlocBuilder<PromosBloc, PromosState>(
          builder: (context, state) {
            if (state.loading && state.promos.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.error != null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(state.error!),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () =>
                          context.read<PromosBloc>().add(PromosStarted()),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              );
            }
            if (state.promos.isEmpty) {
              return Center(child: Text(l10n.noPromos));
            }

            return RefreshIndicator(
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
              '${p.validTo!.day}.${p.validTo!.month}.${p.validTo!.year}');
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
            Text(p.description,
                style: const TextStyle(color: AppColors.textMuted)),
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
                          horizontal: 10, vertical: 6),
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
                    Text(subtitle(),
                        style: const TextStyle(color: AppColors.textMuted)),
                  ],
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 0),
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: p.code));
                      if (context.mounted) {
                        AppToast.success(context, l10n.codeCopied(p.code));
                      }
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: Text(l10n.copy),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity:
                          const VisualDensity(horizontal: -2, vertical: -2),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
