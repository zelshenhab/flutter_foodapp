import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/branch_selector.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_bloc.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_state.dart';

/// Top of the menu: a greeting for the time of day (with the customer's
/// first name once signed in), a short headline, and the chosen branch as a
/// small button that opens the branch picker.
class MenuHeader extends StatelessWidget {
  /// For tests; defaults to the device clock.
  final DateTime? now;

  const MenuHeader({super.key, this.now});

  @override
  Widget build(BuildContext context) {
    // The profile isn't there in every test setup / for guests.
    ProfileBloc? profile;
    try {
      profile = context.read<ProfileBloc>();
    } catch (_) {}

    final l10n = context.l10n;
    final hour = (now ?? DateTime.now()).hour;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: profile == null
                    ? _Greeting(name: null, hour: hour)
                    : BlocSelector<ProfileBloc, ProfileState, String>(
                        bloc: profile,
                        selector: (s) => s.name,
                        builder: (_, name) => _Greeting(name: name, hour: hour),
                      ),
              ),
              const SizedBox(width: 10),
              const Flexible(child: _BranchButton()),
            ],
          ),
          const SizedBox(height: 8),
          // Full width, so it never has to share the line with the branch.
          Text(
            l10n.menuHeadline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 22,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  final String? name;
  final int hour;
  const _Greeting({required this.name, required this.hour});

  @override
  Widget build(BuildContext context) {
    final night = hour >= 17 || hour < 5;
    return Row(
      children: [
        Icon(
          night ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
          size: 15,
          color: AppColors.accent,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            context.l10n.greeting(hour, name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Chosen branch: open/closed dot + short name, opens the picker.
class _BranchButton extends StatelessWidget {
  const _BranchButton();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BranchCubit, RestaurantBranch>(
      builder: (context, branch) {
        final open = branch.openNow;
        return Semantics(
          button: true,
          label: branch.fullAddress,
          child: PressableScale(
            pressedScale: 0.96,
            onTap: () => showBranchPicker(context),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 170),
              padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 6, 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.storefront_rounded,
                    size: 16,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      branch.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Green = open now, grey = closed.
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: open ? AppColors.success : AppColors.textMuted,
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
