import 'package:flutter_foodapp/presentation/support/data/support_inbox.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/delete_account_dialog.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/logout_dialog.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/edit_name_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/auth_language_button.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_bloc.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_event.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/common/widgets/branch_selector.dart'
    show showBranchPicker;
import 'package:flutter_foodapp/presentation/promos/pages/promotions_page.dart';

import '../../orders/bloc/orders_bloc.dart';
import '../../orders/bloc/orders_event.dart';
import '../../orders/pages/orders_page.dart';
import '../widgets/favorites_section.dart';
import '../widgets/last_order_section.dart';
import '../../support/pages/support_page.dart';

import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../widgets/profile_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../common/widgets/status_view.dart';
import '../widgets/profile_blocks.dart';
import '../models/user_profile.dart';
import '../../common/widgets/gold_refresh.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final langCode = context.watch<LocaleCubit>().state.languageCode;

    // Lazy: created the first time the last-order card is shown (signed in).
    return BlocProvider(
      create: (_) => OrdersBloc()..add(OrdersStarted()),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.profile)),
        body: BlocConsumer<ProfileBloc, ProfileState>(
          listenWhen: (p, c) => p.error != c.error,
          listener: (context, state) {
            if (state.error != null) {
              AppToast.error(context, state.error!);
            }
          },
          builder: (context, state) {
            if (state.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.error != null && state.name.isEmpty) {
              return RefreshableStatus(
                onRefresh: () async =>
                    context.read<ProfileBloc>().add(const ProfileStarted()),
                child: StatusView.error(
                  message: state.error!,
                  actionLabel: l10n.retry,
                  onAction: () =>
                      context.read<ProfileBloc>().add(const ProfileStarted()),
                ),
              );
            }

            final name = state.name.isNotEmpty ? state.name : '-';
            final email = state.email ?? '-';

            final headerProfile = UserProfile(
              name: name,
              email: email,
              address: context.watch<BranchCubit>().state.fullAddress,
              notifications: true,
              languageCode: langCode,
              avatarPath: state.avatarUrl,
            );

            return GoldRefresh(
              onRefresh: () async {
                context.read<ProfileBloc>().add(const ProfileStarted());
                context.read<OrdersBloc>().add(OrdersRefreshed());
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  ProfileHeader(
                    profile: headerProfile,
                    onEdit: () => _showEditDataSheet(context, name),
                  ),
                  const PointsCard(),
                  const LastOrderSection(),
                  QuickActions(
                    actions: [
                      QuickAction(
                        Icons.receipt_long_rounded,
                        l10n.myOrders,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const OrdersPage()),
                        ),
                      ),
                      QuickAction(
                        Icons.local_offer_outlined,
                        l10n.promosShort,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PromotionsPage(),
                          ),
                        ),
                      ),
                      QuickAction(
                        Icons.support_agent_rounded,
                        l10n.support,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SupportPage(),
                          ),
                        ).then((_) => SupportInbox.refresh()),
                        badge: SupportInbox.unread,
                      ),
                    ],
                  ),
                  const FavoritesSection(),
                  const SizedBox(height: 4),
                  SettingsGroup(
                    rows: [
                      SettingsRow(
                        icon: Icons.storefront_outlined,
                        title: l10n.branchLabel,
                        value: context.watch<BranchCubit>().state.name,
                        onTap: () => showBranchPicker(context),
                      ),
                      SettingsRow(
                        icon: Icons.language_rounded,
                        title: l10n.language,
                        value: l10n.languageName(langCode),
                        valueLeading: LanguageFlag(code: langCode, size: 18),
                        onTap: () => showLanguagePicker(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _confirmLogout(context),
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(l10n.logout),
                    ),
                  ),
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textMuted,
                        textStyle: const TextStyle(fontSize: 13),
                      ),
                      onPressed: () => _confirmDelete(context),
                      child: Text(l10n.deleteAccount),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// One accidental tap shouldn't sign the customer out (they'd need a new
  /// code from email to come back).
  Future<void> _confirmLogout(BuildContext context) async {
    final profile = context.read<ProfileBloc>().state;
    final ok = await confirmLogout(
      context,
      name: profile.name,
      email: profile.email,
    );
    if (ok != true || !context.mounted) return;
    context.read<AuthBloc>().add(AuthLogoutRequested());
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final points = context.read<ProfileBloc>().state.loyaltyPoints;
    final ok = await confirmDeleteAccount(context, points: points);
    if (ok && context.mounted) await _deleteAccount(context);
  }

  /// Waits for the server before leaving the screen, so a failed delete
  /// doesn't look like a successful one.
  Future<void> _deleteAccount(BuildContext context) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final completer = Completer<bool>();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );

    context.read<AuthBloc>().add(
      AuthDeleteAccountRequested(completer: completer),
    );
    final ok = await completer.future;

    navigator.pop(); // close progress dialog
    if (!context.mounted) return;

    if (ok) {
      navigator.pushNamedAndRemoveUntil('/login', (route) => false);
    } else {
      AppToast.error(context, l10n.deleteAccountFailed);
    }
  }

  /// Only the name can be changed here: the email is the sign-in address
  /// (codes are sent to it), so it isn't editable in the app.
  Future<void> _showEditDataSheet(
    BuildContext context,
    String currentName,
  ) async {
    final bloc = context.read<ProfileBloc>();
    final name = await showEditNameSheet(
      context,
      currentName: currentName != '-' ? currentName : '',
      email: bloc.state.email,
    );
    if (name == null) return;
    bloc
      ..add(ProfileNameChanged(name))
      ..add(const ProfileSaved());
  }
}
