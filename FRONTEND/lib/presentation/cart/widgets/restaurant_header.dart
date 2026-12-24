import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class RestaurantHeader extends StatelessWidget {
  final bool showName;
  final bool showPickupBadge;
  final String? pickupAddress;

  const RestaurantHeader({
    super.key,
    this.showName = false,
    this.showPickupBadge = false,
    this.pickupAddress,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          if (showPickupBadge) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                l10n.pickup,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showName)
                  Text(
                    l10n.appName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                if (pickupAddress != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    pickupAddress!,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
