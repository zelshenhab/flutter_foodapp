import 'package:flutter_foodapp/presentation/support/data/support_inbox.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';

import '../../menu/bloc/menu_bloc.dart';
import '../../menu/bloc/menu_event.dart';
import 'maintenance_view.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

/// Keeps the app in step with the admin dashboard: every [interval] while the
/// app is open (and right when it comes back to the foreground) it re-reads
/// the app config and the menu. Shows [MaintenanceView] while maintenance
/// mode is on.
class LiveSync extends StatefulWidget {
  final Widget child;
  final Duration interval;

  const LiveSync({
    super.key,
    required this.child,
    this.interval = const Duration(seconds: 45),
  });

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
    return SafeSwitcher(
      duration: const Duration(milliseconds: 300),
      child: maintenance
          ? MaintenanceView(
              key: const ValueKey('maintenance'),
              message: message,
              onRetry: _sync,
            )
          : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
    );
  }
}
