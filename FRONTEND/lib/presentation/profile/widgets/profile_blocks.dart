import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/auth_language_button.dart';

import 'package:flutter_foodapp/presentation/support/pages/support_page.dart';
import '../bloc/profile_bloc.dart';
import '../models/loyalty_entry.dart';

/// Big points card: balance, what it's worth, the latest movement.
/// Tap → full points history.
class PointsCard extends StatelessWidget {
  const PointsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final points = context.select<ProfileBloc, int>(
      (b) => b.state.loyaltyPoints,
    );
    final history = context.select<ProfileBloc, List<LoyaltyEntry>>(
      (b) => b.state.loyaltyHistory,
    );
    final last = history.isNotEmpty ? history.first : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: PressableScale(
        pressedScale: 0.98,
        onTap: () => showPointsHistory(context, history),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                AppColors.accent.withValues(alpha: 0.18),
                AppColors.card,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    color: AppColors.accent,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.yourBonuses,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l10n.pointsHistory,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 10,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: points.toDouble()),
                    duration: Motion.slow,
                    curve: Motion.curve,
                    builder: (_, v, __) => Text(
                      '${v.round()}',
                      style: const TextStyle(
                        fontSize: 34,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      l10n.pointsWorth(money(points)),
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (last != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.loyaltyTxTitle(last.type, last.orderId),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    _PointsDelta(last.points, small: true),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PointsDelta extends StatelessWidget {
  final int points;
  final bool small;
  const _PointsDelta(this.points, {this.small = false});

  @override
  Widget build(BuildContext context) => Text(
    points > 0 ? '+$points' : '$points',
    style: TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: small ? 13 : 15,
      color: points > 0 ? AppColors.success : AppColors.textMuted,
    ),
  );
}

/// Full list of points movements.
Future<void> showPointsHistory(
  BuildContext context,
  List<LoyaltyEntry> history,
) {
  HapticFeedback.selectionClick();
  final l10n = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.card,
    builder: (sheet) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheet).height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              l10n.pointsHistory,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: FutureBuilder<int>(
              future: LoyaltyRules.maxRedeemPercent(),
              builder: (_, snap) => Text(
                l10n.howPointsWork(snap.data ?? 30),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Text(
                  l10n.pointsHistoryEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
                itemCount: history.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, indent: 64),
                itemBuilder: (_, i) {
                  final e = history[i];
                  final up = e.points > 0;
                  // The restaurant's own note (manual adjustments) is useful;
                  // the automatic English descriptions are not shown.
                  final note = e.type == 'admin_adjustment'
                      ? e.description
                      : '';
                  final sub = [
                    if (note.isNotEmpty) note,
                    if (e.createdAt != null) formatDateTime(e.createdAt!),
                  ].join(' · ');
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          (up ? AppColors.success : AppColors.textMuted)
                              .withValues(alpha: 0.14),
                      child: Icon(
                        up ? Icons.add_rounded : Icons.remove_rounded,
                        size: 18,
                        color: up ? AppColors.success : AppColors.textMuted,
                      ),
                    ),
                    title: Text(
                      l10n.loyaltyTxTitle(e.type, e.orderId),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: sub.isEmpty
                        ? null
                        : Text(
                            sub,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                    trailing: _PointsDelta(e.points),
                  );
                },
              ),
            ),
        ],
      ),
    ),
  );
}

/// Three big shortcuts side by side: orders, promos, support.
class QuickActions extends StatelessWidget {
  final List<QuickAction> actions;
  const QuickActions({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          for (final (i, a) in actions.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: PressableScale(
                pressedScale: 0.95,
                onTap: () {
                  HapticFeedback.selectionClick();
                  a.onTap();
                },
                child: Container(
                  height: 92,
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              a.icon,
                              color: AppColors.accent,
                              size: 22,
                            ),
                          ),
                          if (a.badge != null)
                            PositionedDirectional(
                              top: -4,
                              end: -8,
                              child: ValueListenableBuilder<int>(
                                valueListenable: a.badge!,
                                builder: (_, n, __) => n > 0
                                    ? UnreadBadge(count: n)
                                    : const SizedBox.shrink(),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          a.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class QuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Optional count shown as a gold dot/badge on the icon.
  final ValueListenable<int>? badge;
  const QuickAction(this.icon, this.label, this.onTap, {this.badge});
}

/// One card holding several settings rows, separated by thin lines.
class SettingsGroup extends StatelessWidget {
  final List<Widget> rows;
  const SettingsGroup({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 60),
            r,
          ],
        ],
      ),
    );
  }
}

/// Settings row: gold icon in a soft circle, title, value, chevron.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final Widget? valueLeading;
  final VoidCallback onTap;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.value,
    this.valueLeading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.accent, size: 19),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (valueLeading != null) ...[
                    valueLeading!,
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      value ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Language picker sheet (replaces the old dropdown).
Future<void> showLanguagePicker(BuildContext context) {
  final cubit = context.read<LocaleCubit>();
  final current = cubit.state.languageCode;
  final l10n = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.card,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final code in LocaleCubit.supportedCodes)
            ListTile(
              leading: LanguageFlag(code: code, size: 22),
              title: Text(l10n.languageName(code)),
              trailing: code == current
                  ? const Icon(Icons.check_rounded, color: AppColors.accent)
                  : null,
              onTap: () {
                Navigator.pop(sheet);
                if (code != current) cubit.setLocale(code);
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
