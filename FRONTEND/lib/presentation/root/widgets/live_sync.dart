import 'package:flutter_foodapp/presentation/support/data/support_inbox.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';

import '../../menu/bloc/menu_bloc.dart';
import '../../menu/bloc/menu_event.dart';
import 'package:flutter_foodapp/core/app_config/app_version.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'maintenance_view.dart';
import 'update_required_view.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

/// Keeps the app in step with the admin dashboard: every [interval] while the
/// app is open (and right when it comes back to the foreground) it re-reads
/// the app config and the menu. Shows [MaintenanceView] while maintenance
/// mode is on, [UpdateRequiredView] when this version is too old, and the
/// admin's message to all customers once.
class LiveSync extends StatefulWidget {
  final Widget child;
  final Duration interval;

  /// This build's version (overridable in tests).
  final String appVersion;

  const LiveSync({
    super.key,
    required this.child,
    this.interval = const Duration(seconds: 45),
    this.appVersion = kAppVersion,
  });

  static const seenBroadcastKey = 'broadcast_seen_id';

  @override
  State<LiveSync> createState() => _LiveSyncState();
}

class _LiveSyncState extends State<LiveSync> with WidgetsBindingObserver {
  Timer? _timer;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(widget.interval, (_) {
      if (_foreground) _sync();
    });
    SupportInbox.refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeShowBroadcast(context.read<AppConfigCubit>().state);
    });
  }

  bool _showingBroadcast = false;

  /// The admin's message to all customers — once per message id.
  Future<void> _maybeShowBroadcast(AppConfig config) async {
    final b = config.broadcast;
    if (b == null || _showingBroadcast || !_foreground) return;
    if (config.maintenanceMode ||
        isVersionBelow(widget.appVersion, config.minAppVersion)) {
      return;
    }
    _showingBroadcast = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if ((prefs.getInt(LiveSync.seenBroadcastKey) ?? 0) >= b.id) return;
      await prefs.setInt(LiveSync.seenBroadcastKey, b.id);
      if (!mounted) return;
      final l10n = context.l10n;
      await showAppSheet<void>(
        context,
        icon: Icons.campaign_rounded,
        title: b.title.isEmpty ? l10n.appName : b.title,
        children: (sheet) => [
          if (b.body.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
              child: Text(
                b.body,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: AppColors.text,
                ),
              ),
            ),
          ElevatedButton(
            onPressed: () => Navigator.pop(sheet),
            child: Text(l10n.gotIt),
          ),
        ],
      );
    } catch (e) {
      debugPrint('Broadcast not shown: $e');
    } finally {
      _showingBroadcast = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _sync();
  }

  Future<void> _sync() async {
    if (!mounted) return;
    final config = context.read<AppConfigCubit>();
    final menu = context.read<MenuBloc>();
    // Answers from support → badge on Profile / Support.
    unawaited(SupportInbox.refresh());
    await config.refresh();
    if (!config.state.maintenanceMode) menu.add(MenuSynced());
  }

  @override
  Widget build(BuildContext context) {
    final maintenance = context.select<AppConfigCubit, bool>(
      (c) => c.state.maintenanceMode,
    );
    final message = context.select<AppConfigCubit, String>(
      (c) => c.state.maintenanceMessage,
    );
    final outdated = context.select<AppConfigCubit, bool>(
      (c) => isVersionBelow(widget.appVersion, c.state.minAppVersion),
    );
    return BlocListener<AppConfigCubit, AppConfig>(
      listenWhen: (p, c) =>
          p.broadcast != c.broadcast ||
          p.maintenanceMode != c.maintenanceMode ||
          p.minAppVersion != c.minAppVersion,
      listener: (context, config) => _maybeShowBroadcast(config),
      child: SafeSwitcher(
        duration: const Duration(milliseconds: 300),
        child: outdated
            ? UpdateRequiredView(key: const ValueKey('update'), onRetry: _sync)
            : maintenance
            ? MaintenanceView(
                key: const ValueKey('maintenance'),
                message: message,
                onRetry: _sync,
              )
            : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
      ),
    );
  }
}
