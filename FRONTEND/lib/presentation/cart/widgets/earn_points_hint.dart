import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

import '../bloc/cart_bloc.dart';

/// "You'll earn +15 points with this order" — same formula as the server.
class EarnPointsHint extends StatelessWidget {
  const EarnPointsHint({super.key});

  @override
  Widget build(BuildContext context) {
    final total = context.select<CartBloc, double>((b) => b.state.grandTotal);

    return FutureBuilder<int>(
      future: LoyaltyRules.pointsPerThousand(),
      builder: (context, snap) {
        final points = snap.hasData ? LoyaltyRules.earned(total, snap.data!) : 0;
        if (points <= 0) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.stars_rounded, color: AppColors.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.earnPointsHint(points),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
