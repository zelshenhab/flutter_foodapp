import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/profile/models/user_profile.dart';

import '../bloc/profile_bloc.dart';

/// Profile header: initials avatar, name + email, and the bonus balance
/// (previously a separate card) with a shortcut to promotions.
class ProfileHeader extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEdit;
  final VoidCallback? onViewPromos;

  const ProfileHeader({
    super.key,
    required this.profile,
    required this.onEdit,
    this.onViewPromos,
  });

  static String initials(String name, String? email) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty && p != '-');
    if (parts.isNotEmpty) {
      return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
    }
    final e = (email ?? '').trim();
    return e.isNotEmpty && e != '-' ? e.characters.first.toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = (profile.name ?? '').trim();
    final displayName = name.isEmpty || name == '-' ? l10n.guestUser : name;
    final points = context.select<ProfileBloc, int>(
      (b) => b.state.loyaltyPoints,
    );

    return FadeSlideIn(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Initials avatar with a thin gold ring.
                Container(
                  width: 64,
                  height: 64,
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent,
                  ),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                    ),
                    child: Text(
                      initials(name, profile.email),
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.edit,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, color: AppColors.accent),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.stars_rounded, color: AppColors.accent, size: 22),
                const SizedBox(width: 8),
                Text(
                  l10n.bonusBalance,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(width: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: points.toDouble()),
                  duration: Motion.slow,
                  curve: Motion.curve,
                  builder: (_, v, __) => Text(
                    '${v.round()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                ),
                const Spacer(),
                if (onViewPromos != null)
                  TextButton(
                    onPressed: onViewPromos,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.viewPromos),
                        const Icon(Icons.chevron_right_rounded, size: 18),
                      ],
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
