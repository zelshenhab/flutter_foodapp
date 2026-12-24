import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_state.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class SummaryPanel extends StatefulWidget {
  final bool pickup;
  final String? pickupAddress;

  const SummaryPanel({super.key, this.pickup = false, this.pickupAddress});

  @override
  State<SummaryPanel> createState() => _SummaryPanelState();
}

class _SummaryPanelState extends State<SummaryPanel>
    with SingleTickerProviderStateMixin {
  // Gold shine that crosses the summary once when a promo code lands.
  late final AnimationController _sweep;

  bool get pickup => widget.pickup;
  String? get pickupAddress => widget.pickupAddress;

  @override
  void initState() {
    super.initState();
    _sweep = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocListener<CartBloc, CartState>(
      listenWhen: (p, n) =>
          n.discount > p.discount &&
          (n.promoCode ?? '').isNotEmpty &&
          p.promoCode != n.promoCode,
      listener: (_, __) => _sweep.forward(from: 0),
      child: _buildSummary(l10n),
    );
  }

  Widget _buildSummary(AppLocalizations l10n) {
    return BlocBuilder<CartBloc, CartState>(
      buildWhen: (p, n) =>
          p.subtotal != n.subtotal ||
          p.discount != n.discount ||
          p.deliveryFee != n.deliveryFee ||
          p.total != n.total ||
          p.promoCode != n.promoCode,
      builder: (context, state) {
        final rows = Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              if (pickup && pickupAddress != null) ...[
                _infoChip(l10n.pickupAt(pickupAddress!)),
                const SizedBox(height: 8),
              ],
              _row(l10n.orderSum, money(state.subtotal)),
              if (state.discount > 0)
                _countRow(l10n.discount, state.discount, prefix: '-'),
              if (!pickup && state.deliveryFee > 0)
                _row(l10n.serviceFee, money(state.deliveryFee)),
              const Divider(color: AppColors.border),
              _countRow(l10n.total, state.total, bold: true),
            ],
          ),
        );
        return Stack(
          children: [
            rows,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _sweep,
                  builder: (_, __) {
                    final t = _sweep.value;
                    if (t == 0 || t == 1) return const SizedBox.shrink();
                    // A soft diagonal gold band moving left to right.
                    final c = -0.4 + t * 1.8;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: const Alignment(-1, -0.3),
                          end: const Alignment(1, 0.3),
                          colors: [
                            AppColors.accent.withValues(alpha: 0),
                            AppColors.accent.withValues(alpha: 0.22),
                            AppColors.accent.withValues(alpha: 0),
                          ],
                          stops: [
                            (c - 0.18).clamp(0.0, 1.0),
                            c.clamp(0.0, 1.0),
                            (c + 0.18).clamp(0.0, 1.0),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Amount that counts to its new value (e.g. the total dropping after a
  /// promo code) instead of jumping.
  Widget _countRow(
    String l,
    double value, {
    bool bold = false,
    String prefix = '',
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: const Duration(milliseconds: 1500),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => _row(l, money(v, sign: prefix), bold: bold),
    );
  }

  Widget _row(String l, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChip(String text) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
