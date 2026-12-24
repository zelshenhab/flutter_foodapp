import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

/// Wraps the whole app: a slim bar drops in under the status bar when the
/// phone loses its connection ("No internet"), turns green for a moment
/// when it's back, then slides away. The page below moves down with it,
/// so nothing is covered.
class OfflineBanner extends StatefulWidget {
  final Widget child;

  /// For tests: start in this state and don't listen to the system.
  final bool? debugOnline;

  /// For tests: connection changes to react to instead of the system's.
  final Stream<List<ConnectivityResult>>? debugChanges;

  const OfflineBanner({
    super.key,
    required this.child,
    this.debugOnline,
    this.debugChanges,
  });

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

enum _Bar { hidden, offline, back }

class _OfflineBannerState extends State<OfflineBanner> {
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _hideTimer;
  _Bar _bar = _Bar.hidden;

  @override
  void initState() {
    super.initState();
    if (widget.debugOnline != null) {
      _bar = widget.debugOnline! ? _Bar.hidden : _Bar.offline;
    }
    if (widget.debugChanges != null) {
      _sub = widget.debugChanges!.listen(_onResult);
    }
    if (widget.debugOnline != null || widget.debugChanges != null) return;
    try {
      final c = Connectivity();
      c.checkConnectivity().then(_onResult, onError: (_) {});
      _sub = c.onConnectivityChanged.listen(_onResult, onError: (_) {});
    } catch (_) {
      // No plugin (tests / unsupported platform): never show the bar.
    }
  }

  void _onResult(List<ConnectivityResult> r) {
    if (!mounted) return;
    final offline = r.isEmpty || r.every((x) => x == ConnectivityResult.none);
    if (offline) {
      _hideTimer?.cancel();
      setState(() => _bar = _Bar.offline);
    } else if (_bar == _Bar.offline) {
      setState(() => _bar = _Bar.back);
      _hideTimer?.cancel();
      _hideTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _bar = _Bar.hidden);
      });
    }
    // Repeated "online" reports (Wi-Fi + mobile, etc.) while the green bar
    // is up must not touch its timer, or it would never go away.
  }

  @override
  void dispose() {
    _sub?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final show = _bar != _Bar.hidden;
    final back = _bar == _Bar.back;
    final top = mq.padding.top;

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: show ? top + 30 : 0,
          width: double.infinity,
          color: back ? AppColors.success : AppColors.surface,
          padding: EdgeInsets.only(top: top),
          clipBehavior: Clip.hardEdge,
          decoration: null,
          child: show
              // Material gives the text the app's font (we're above the pages).
              ? Material(
                  type: MaterialType.transparency,
                  child: Center(
                    child: SafeSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Row(
                        key: ValueKey(back),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            back ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                            size: 16,
                            color: back ? Colors.white : AppColors.accent,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              back
                                  ? context.l10n.backOnline
                                  : context.l10n.offlineShort,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: back ? Colors.white : AppColors.text,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : null,
        ),
        Expanded(
          // The bar already covers the status bar area.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: show,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
