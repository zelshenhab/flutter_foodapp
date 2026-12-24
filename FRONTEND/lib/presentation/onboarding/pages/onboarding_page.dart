import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/widgets/auth_language_button.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

/// Darker gold of the logo gradient (already used across the app).
const _deepGold = Color.fromARGB(255, 116, 94, 20);
const _lightGold = Color.fromARGB(255, 198, 167, 66);

/// Three swipeable intro screens shown once, on the very first launch of a
/// signed-out user. "Skip" / "Get started" go to the sign-in screen.
class OnboardingPage extends StatefulWidget {
  /// Where to go when done (the sign-in screen in the app).
  final String nextRoute;

  /// Screen to open on (0–2); for tests and previews.
  final int initialPage;

  const OnboardingPage({
    super.key,
    this.nextRoute = '/login',
    this.initialPage = 0,
  });

  static const _seenKey = 'onboarding_seen';

  /// True until the user has finished or skipped the intro once.
  static Future<bool> shouldShow() async {
    try {
      final p = await SharedPreferences.getInstance();
      return !(p.getBool(_seenKey) ?? false);
    } catch (_) {
      return false;
    }
  }

  static Future<void> markSeen() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_seenKey, true);
    } catch (_) {}
  }

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  static const _count = 3;
  late final PageController _pages;
  late final AnimationController _loop;
  int _index = 0;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialPage.clamp(0, _count - 1);
    _pages = PageController(initialPage: _index);
    // One gentle, endless beat that drives every illustration.
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _loop.dispose();
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_leaving) return;
    _leaving = true;
    HapticFeedback.lightImpact();
    await OnboardingPage.markSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(widget.nextRoute);
  }

  void _next() {
    if (_index >= _count - 1) {
      _finish();
      return;
    }
    HapticFeedback.selectionClick();
    _pages.nextPage(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = _index == _count - 1;
    final slides = [
      (_LogoArt(loop: _loop), l10n.onb1Title, l10n.onb1Sub),
      (_OrderArt(loop: _loop), l10n.onb2Title, l10n.onb2Sub),
      (_PointsArt(loop: _loop), l10n.onb3Title, l10n.onb3Sub),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Language on one side, Skip on the other.
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 0),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    const AuthLanguageButton(),
                    const SizedBox(width: 8),
                    const Spacer(),
                    Flexible(
                      flex: 4,
                      child: AnimatedOpacity(
                        opacity: last ? 0 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: last,
                          child: TextButton(
                            onPressed: _finish,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textMuted,
                            ),
                            child: Text(
                              l10n.onbSkip,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _count,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _Slide(
                  pages: _pages,
                  index: i,
                  art: slides[i].$1,
                  title: slides[i].$2,
                  subtitle: slides[i].$3,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _Dots(count: _count, index: _index),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _next,
                  child: SafeSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Row(
                      key: ValueKey(last),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            last ? l10n.onbStart : l10n.onbNext,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          last
                              ? Icons.check_rounded
                              : Directionality.of(context) == TextDirection.rtl
                              ? Icons.arrow_back_rounded
                              : Icons.arrow_forward_rounded,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One screen: illustration on top, title and text below. While swiping,
/// the art drifts a little slower than the page and fades (parallax).
class _Slide extends StatelessWidget {
  final PageController pages;
  final int index;
  final Widget art;
  final String title;
  final String subtitle;

  const _Slide({
    required this.pages,
    required this.index,
    required this.art,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedBuilder(
      animation: pages,
      builder: (context, _) {
        double delta = 0;
        if (pages.hasClients && pages.position.haveDimensions) {
          delta = (pages.page ?? 0) - index;
        }
        final d = delta.clamp(-1.0, 1.0);
        final fade = (1 - d.abs() * 0.8).clamp(0.0, 1.0);
        final w = MediaQuery.sizeOf(context).width;
        final shift = (rtl ? -1 : 1) * d * w;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              Expanded(
                child: Opacity(
                  opacity: fade,
                  child: Transform.translate(
                    // Art lags behind the page → depth.
                    offset: Offset(shift * 0.35, 0),
                    child: Transform(
                      alignment: Alignment.center,
                      // Turns a little, like a card, as it slides away.
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY((rtl ? 1 : -1) * d * 0.45)
                        ..scaleByDouble(
                          1 - d.abs() * 0.12,
                          1 - d.abs() * 0.12,
                          1,
                          1,
                        ),
                      child: Center(child: art),
                    ),
                  ),
                ),
              ),
              Opacity(
                opacity: fade,
                child: Transform.translate(
                  offset: Offset(shift * 0.15, 0),
                  child: Column(
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _Dots extends StatelessWidget {
  final int count;
  final int index;
  const _Dots({required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == index ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? AppColors.accent : AppColors.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

// ——— Illustrations (drawn with widgets, scale to the space they get) ———

/// Square that fits the free space, capped so tablets don't get giant art.
class _ArtBox extends StatelessWidget {
  final Widget Function(double size) builder;
  const _ArtBox({required this.builder});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, c) {
        final s = math.min(math.min(c.maxWidth, c.maxHeight), 340.0);
        return SizedBox(width: s, height: s, child: builder(s));
      },
    );
  }
}

/// Soft round gold glow used behind every illustration.
Widget _glow(double size, double strength) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    gradient: RadialGradient(
      colors: [
        AppColors.accent.withValues(alpha: strength),
        AppColors.accent.withValues(alpha: 0),
      ],
    ),
  ),
);

/// 1 — the gold logo floating, with a breathing glow and orbiting sparkles.
class _LogoArt extends StatelessWidget {
  final Animation<double> loop;
  const _LogoArt({required this.loop});

  @override
  Widget build(BuildContext context) {
    return _ArtBox(
      builder: (s) => AnimatedBuilder(
        animation: loop,
        builder: (_, __) {
          final t = loop.value * 2 * math.pi;
          final float = math.sin(t) * s * 0.025;
          return Stack(
            alignment: Alignment.center,
            children: [
              _glow(s, 0.14 + 0.06 * math.sin(t)),
              // Thin gold ring.
              Container(
                width: s * 0.82,
                height: s * 0.82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.25),
                  ),
                ),
              ),
              for (var i = 0; i < 6; i++)
                Transform.translate(
                  offset: Offset.fromDirection(
                    t / 2 + i * math.pi / 3,
                    s * 0.41,
                  ),
                  child: Container(
                    width: i.isEven ? 7 : 4,
                    height: i.isEven ? 7 : 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (i.isEven ? AppColors.accent : _lightGold)
                          .withValues(alpha: 0.85),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(0, float),
                child: Image.asset(
                  'assets/images/logo_gold.png',
                  width: s * 0.72,
                  height: s * 0.72,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.bakery_dining_rounded,
                    size: s * 0.4,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 2 — a big shopping bag, a branch and a "ready" check around it.
class _OrderArt extends StatelessWidget {
  final Animation<double> loop;
  const _OrderArt({required this.loop});

  @override
  Widget build(BuildContext context) {
    return _ArtBox(
      builder: (s) => AnimatedBuilder(
        animation: loop,
        builder: (_, __) {
          final t = loop.value * 2 * math.pi;
          Widget bubble(
            IconData icon,
            double size,
            double phase, {
            bool gold = false,
          }) => Transform.translate(
            offset: Offset(0, math.sin(t + phase) * s * 0.025),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: gold ? AppColors.accent : AppColors.surface,
                border: Border.all(
                  color: gold ? AppColors.accent : AppColors.border,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black45,
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: size * 0.48,
                color: gold ? Colors.white : AppColors.accent,
              ),
            ),
          );

          return Stack(
            alignment: Alignment.center,
            children: [
              _glow(s, 0.13),
              // The bag, gently tilting.
              Transform.rotate(
                angle: math.sin(t) * 0.04,
                child: Container(
                  width: s * 0.5,
                  height: s * 0.5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(s * 0.12),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.accent, _deepGold],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.25),
                        blurRadius: 30,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.shopping_bag_rounded,
                    size: s * 0.26,
                    color: Colors.white,
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(-0.82, -0.62),
                child: bubble(Icons.storefront_rounded, s * 0.22, 0),
              ),
              Align(
                alignment: const Alignment(0.85, -0.2),
                child: bubble(Icons.bolt_rounded, s * 0.17, 2),
              ),
              Align(
                alignment: const Alignment(0.5, 0.82),
                child: bubble(Icons.check_rounded, s * 0.19, 4, gold: true),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 3 — a gold loyalty card with a shine passing over it and a promo ticket.
class _PointsArt extends StatelessWidget {
  final Animation<double> loop;
  const _PointsArt({required this.loop});

  @override
  Widget build(BuildContext context) {
    return _ArtBox(
      builder: (s) => AnimatedBuilder(
        animation: loop,
        builder: (_, __) {
          final v = loop.value;
          final t = v * 2 * math.pi;
          // The shine crosses during the first part of each beat.
          final shine = -0.6 + (v / 0.55).clamp(0.0, 1.0) * 2.2;
          final cardW = s * 0.86;
          final cardH = cardW * 0.6;
          return Stack(
            alignment: Alignment.center,
            children: [
              _glow(s, 0.13),
              Transform.translate(
                offset: Offset(0, -s * 0.06 + math.sin(t) * s * 0.015),
                child: Transform.rotate(
                  angle: -0.06,
                  child: Container(
                    width: cardW,
                    height: cardH,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(s * 0.06),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_lightGold, AppColors.accent, _deepGold],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 24,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Padding(
                          padding: EdgeInsets.all(s * 0.05),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.stars_rounded,
                                    color: Colors.white,
                                    size: s * 0.09,
                                  ),
                                  const Spacer(),
                                  Image.asset(
                                    'assets/images/logo_gold.png',
                                    width: s * 0.12,
                                    height: s * 0.12,
                                    color: Colors.white,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              FittedBox(
                                child: Text(
                                  '+125',
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontSize: s * 0.13,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    height: 1,
                                  ),
                                ),
                              ),
                              SizedBox(height: s * 0.02),
                              // Progress bar to the next reward.
                              Container(
                                height: s * 0.022,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                alignment: AlignmentDirectional.centerStart,
                                child: FractionallySizedBox(
                                  widthFactor: 0.62,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Moving shine.
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: const Alignment(-1, -0.4),
                                end: const Alignment(1, 0.4),
                                colors: [
                                  Colors.white.withValues(alpha: 0),
                                  Colors.white.withValues(alpha: 0.35),
                                  Colors.white.withValues(alpha: 0),
                                ],
                                stops: [
                                  (shine - 0.15).clamp(0.0, 1.0),
                                  shine.clamp(0.0, 1.0),
                                  (shine + 0.15).clamp(0.0, 1.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Promo ticket peeking from below.
              Align(
                alignment: const Alignment(0.62, 0.86),
                child: Transform.rotate(
                  angle: 0.1 + math.sin(t + 1) * 0.04,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: s * 0.045,
                      vertical: s * 0.03,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(s * 0.04),
                      border: Border.all(color: AppColors.accent),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black45,
                          blurRadius: 12,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_offer_rounded,
                          size: s * 0.07,
                          color: AppColors.accent,
                        ),
                        SizedBox(width: s * 0.02),
                        Text(
                          '−10%',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: s * 0.06,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
