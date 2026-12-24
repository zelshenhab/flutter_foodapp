import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_bloc.dart';
import 'package:flutter_foodapp/presentation/auth/pages/login_info_page.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_tabs.dart';
import 'package:flutter_foodapp/presentation/promos/pages/promotions_page.dart';

/// One swipeable banner instead of a stack of cards above the menu:
/// the dashboard announcement, the welcome offer, the customer's points and,
/// for guests, "sign in". Turns by itself every few seconds (not when the
/// system asks for less motion), with dots underneath.
class MenuBannerCarousel extends StatefulWidget {
  /// Skips the sign-in check (tests).
  final bool? debugIsGuest;

  const MenuBannerCarousel({super.key, this.debugIsGuest});

  static const autoplay = Duration(seconds: 5);

  @override
  State<MenuBannerCarousel> createState() => _MenuBannerCarouselState();
}

class _MenuBannerCarouselState extends State<MenuBannerCarousel> {
  final _pager = PageController();
  Timer? _timer;
  int _page = 0;
  int _count = 0;
  bool? _guest;

  @override
  void initState() {
    super.initState();
    _guest = widget.debugIsGuest;
    if (_guest == null) _checkGuest();
    _restartTimer();
  }

  Future<void> _checkGuest() async {
    final loggedIn = await AuthSession.isLoggedIn();
    if (mounted) setState(() => _guest = !loggedIn);
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(MenuBannerCarousel.autoplay, (_) => _next());
  }

  void _next() {
    if (!mounted || _count < 2 || !_pager.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _pager.animateToPage(
      (_page + 1) % _count,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pager.dispose();
    super.dispose();
  }

  void _openLogin() {
    AuthBloc? auth;
    try {
      auth = context.read<AuthBloc>();
    } catch (_) {}
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => auth == null
            ? const LoginInfoPage()
            : BlocProvider.value(value: auth, child: const LoginInfoPage()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String announcement = '';
    try {
      announcement = context.select<AppConfigCubit, String>(
        (c) => c.state.announcement.trim(),
      );
    } catch (_) {}
    int points = 0;
    try {
      points = context.select<CartBloc, int>(
        (b) => b.state.availablePoints ?? 0,
      );
    } catch (_) {}

    final slides = <Widget>[
      if (announcement.isNotEmpty)
        _Slide(
          key: const ValueKey('announcement'),
          icon: Icons.campaign_rounded,
          title: announcement,
        ),
      _Slide(
        key: const ValueKey('promo'),
        icon: Icons.local_offer_rounded,
        title: l10n.promoDiscount30,
        subtitle: l10n.promoFirstOrder,
        filled: true,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PromotionsPage()),
        ),
      ),
      if (points > 0)
        _Slide(
          key: const ValueKey('points'),
          icon: Icons.stars_rounded,
          title: l10n.pointsBannerTitle(points),
          subtitle: l10n.pointsBannerSub(money(points)),
          onTap: () => AppTabs.go(1),
        ),
      if (_guest == true)
        _Slide(
          key: const ValueKey('guest'),
          icon: Icons.person_rounded,
          title: l10n.signIn,
          subtitle: l10n.guestBrowseHint,
          onTap: _openLogin,
        ),
    ];
    _count = slides.length;
    if (_page >= _count) _page = 0;

    // Room for two lines of title + two of subtitle at any text size, so
    // the text never gets cut in the middle of a line.
    final height = MediaQuery.textScalerOf(context).scale(74) + 30;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          SizedBox(
            height: height,
            child: NotificationListener<ScrollStartNotification>(
              // The customer swiped: give them the full time on this slide.
              onNotification: (n) {
                if (n.dragDetails != null) _restartTimer();
                return false;
              },
              child: PageView(
                controller: _pager,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final s in slides)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: s,
                    ),
                ],
              ),
            ),
          ),
          if (_count > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _count; i++)
                  AnimatedContainer(
                    duration: Motion.normal,
                    curve: Motion.curve,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.accent : AppColors.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One banner: icon, title, optional subtitle and a large faint icon in the
/// corner. [filled] = the gold "offer" style.
class _Slide extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool filled;
  final VoidCallback? onTap;

  const _Slide({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.filled = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.black : AppColors.text;
    final sub = filled
        ? Colors.black.withValues(alpha: 0.72)
        : AppColors.textMuted;
    final radius = BorderRadius.circular(20);

    return PressableScale(
      enabled: onTap != null,
      pressedScale: 0.98,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: filled
              ? const LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [
                    Color.fromARGB(255, 251, 206, 58),
                    Color.fromARGB(255, 168, 135, 28),
                  ],
                )
              : LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [
                    Color.alphaBlend(
                      AppColors.accent.withValues(alpha: 0.16),
                      AppColors.card,
                    ),
                    AppColors.card,
                  ],
                ),
          border: filled
              ? null
              : Border.all(color: AppColors.accent.withValues(alpha: 0.28)),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              // Big faint icon in the corner.
              PositionedDirectional(
                end: -14,
                bottom: -22,
                child: Icon(
                  icon,
                  size: 112,
                  color: (filled ? Colors.black : AppColors.accent).withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? Colors.black.withValues(alpha: 0.12)
                            : AppColors.accent.withValues(alpha: 0.15),
                      ),
                      child: Icon(
                        icon,
                        size: 22,
                        color: filled ? Colors.black : AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: subtitle == null ? 3 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontSize: 15.5,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: sub,
                                fontSize: 12.5,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (onTap != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        color: filled
                            ? Colors.black.withValues(alpha: 0.6)
                            : AppColors.textMuted,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
