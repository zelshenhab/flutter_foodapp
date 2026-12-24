import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/services/map_service.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_sheet.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/launchers.dart';

Future<void> showBranchPicker(BuildContext context) async {
  final l10n = context.l10n;
  final cubit = context.read<BranchCubit>();
  final currentId = cubit.state.id;

  await showAppSheet<void>(
    context,
    icon: Icons.storefront_rounded,
    title: l10n.selectRestaurantAddress,
    subtitle: l10n.locationKazan,
    children: (sheet) => [
      for (final branch in cubit.branches)
        SheetOption(
          selected: branch.id == currentId,
          onTap: () async {
            await cubit.select(branch.id);
            if (sheet.mounted) Navigator.pop(sheet);
          },
          leading: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: branch.id == currentId ? AppColors.accent : AppColors.card,
            ),
            child: Icon(
              Icons.storefront_rounded,
              size: 22,
              color: branch.id == currentId
                  ? AppColors.background
                  : AppColors.textMuted,
            ),
          ),
          body: _BranchInfo(branch: branch),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (branch.phone != null) ...[
                _RoundButton(
                  tooltip: l10n.callBranch,
                  icon: Icons.call_outlined,
                  onTap: () => openTel(branch.phone!),
                ),
                const SizedBox(width: 8),
              ],
              _MapButton(branch: branch),
            ],
          ),
        ),
    ],
  );
}

class _BranchInfo extends StatelessWidget {
  final RestaurantBranch branch;
  const _BranchInfo({required this.branch});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final open = branch.openNow;
    final status = open
        ? branch.hours
        : (branch.opensAt != null
              ? l10n.closedCheckout(branch.opensAt!)
              : l10n.closedNow);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          branch.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          branch.street,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        if (status != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: open ? AppColors.success : AppColors.error,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  status,
                  // Opening hours ("09:00–21:00") read left to right.
                  textDirection: open ? TextDirection.ltr : null,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: open ? AppColors.textMuted : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MapButton extends StatelessWidget {
  final RestaurantBranch branch;
  const _MapButton({required this.branch});

  @override
  Widget build(BuildContext context) {
    return _RoundButton(
      tooltip: context.l10n.openInMaps,
      icon: Icons.near_me_outlined,
      onTap: () => openMapQuery(branch.mapQuery),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.card,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 18, color: AppColors.accent),
          ),
        ),
      ),
    );
  }
}

/// Compact tappable chip used in menu header / cart.
class BranchSelectorTile extends StatelessWidget {
  final bool compact;

  const BranchSelectorTile({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    const muted = AppColors.textMuted;
    const chipBg = AppColors.surface;
    const border = AppColors.border;
    const accent = AppColors.accent;

    return BlocBuilder<BranchCubit, RestaurantBranch>(
      builder: (context, branch) {
        if (compact) {
          return GestureDetector(
            onTap: () => showBranchPicker(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: chipBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: muted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      branch.fullAddress,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 16,
                    color: accent,
                  ),
                ],
              ),
            ),
          );
        }

        return ListTile(
          leading: const Icon(Icons.storefront, color: accent),
          title: Text(
            branch.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(branch.street, style: const TextStyle(color: muted)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showBranchPicker(context),
        );
      },
    );
  }
}
