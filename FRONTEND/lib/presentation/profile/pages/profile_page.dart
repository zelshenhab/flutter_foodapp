import 'package:flutter_foodapp/presentation/support/data/support_inbox.dart';
import 'dart:async';
import 'package:flutter/material.dart';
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

import '../../orders/pages/orders_page.dart';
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

    return Scaffold(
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
                        MaterialPageRoute(builder: (_) => const SupportPage()),
                      ).then((_) => SupportInbox.refresh()),
                      badge: SupportInbox.unread,
                    ),
                  ],
                ),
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
    );
  }

  /// One accidental tap shouldn't sign the customer out (they'd need a new
  /// code from email to come back).
  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    context.read<AuthBloc>().add(AuthLogoutRequested());
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  void _confirmDelete(BuildContext context) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l10n.deleteAccount),
        content: Text(l10n.deleteAccountConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(d);
              await _deleteAccount(context);
            },
            child: Text(
              l10n.delete,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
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
  void _showEditDataSheet(BuildContext context, String currentName) {
    final l10n = context.l10n;
    final nameCtrl = TextEditingController(
      text: currentName != '-' ? currentName : '',
    );

    const fieldBg = AppColors.surface;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.editData,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              _buildLabel(l10n.name),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: AppColors.text),
                decoration: _inputDecoration(l10n.enterName, fieldBg),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) {
                      AppToast.error(context, l10n.enterName);
                      return;
                    }

                    final bloc = context.read<ProfileBloc>();
                    bloc
                      ..add(ProfileNameChanged(name))
                      ..add(const ProfileSaved());

                    Navigator.pop(context);
                  },
                  child: Text(l10n.save),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLabel(String text) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white70,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  InputDecoration _inputDecoration(String hint, Color fieldBg) {
    const borderColor = AppColors.border;
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted),
      filled: true,
      fillColor: fieldBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accent),
      ),
    );
  }
}
