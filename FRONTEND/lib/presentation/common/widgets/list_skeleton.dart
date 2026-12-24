import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import 'animations.dart';

/// Shimmering list of card placeholders shaped like the real cards
/// (orders, promos), shown while the first page loads.
class CardListSkeleton extends StatelessWidget {
  final int count;

  /// Show the bottom row (e.g. an order's item thumbnails / promo button).
  final bool withFooter;

  const CardListSkeleton({super.key, this.count = 5, this.withFooter = true});

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h, {double r = 6}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(r),
      ),
    );

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: count,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          // Shimmer only the placeholder shapes, not the card outline.
          child: AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [bar(110, 14), const Spacer(), bar(70, 10)]),
                const SizedBox(height: 12),
                bar(90, 22, r: 11),
                const SizedBox(height: 12),
                bar(double.infinity, 10),
                const SizedBox(height: 6),
                bar(180, 10),
                if (withFooter) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [bar(80, 12), const Spacer(), bar(96, 34, r: 10)],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
