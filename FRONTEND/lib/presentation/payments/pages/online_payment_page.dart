import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/utils/payment_launcher.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_event.dart';

import '../bloc/payment_bloc.dart';
import '../bloc/payment_event.dart';
import '../bloc/payment_state.dart';
import 'payment_failed_page.dart';
import 'payment_success_page.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_image.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

class OnlinePaymentPage extends StatefulWidget {
  final double amount;
  final String currency;
  final String? description;
  final String? addressText;
  final String? branchId;

  /// For tests: a ready bloc (no order is created, no links are watched).
  final PaymentBloc? debugBloc;

  const OnlinePaymentPage({
    super.key,
    required this.amount,
    this.currency = 'RUB',
    this.description,
    this.addressText,
    this.branchId,
    this.debugBloc,
  });

  @override
  State<OnlinePaymentPage> createState() => _OnlinePaymentPageState();
}

class _OnlinePaymentPageState extends State<OnlinePaymentPage>
    with WidgetsBindingObserver {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;

  late final PaymentBloc _paymentBloc;

  bool _paymentPageOpened = false;
  bool _verificationTriggered = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    if (widget.debugBloc != null) {
      _paymentBloc = widget.debugBloc!;
      return;
    }

    /// Create bloc BEFORE widget tree
    _paymentBloc = PaymentBloc()
      ..add(
        PaymentStarted(
          amount: widget.amount,
          currency: widget.currency,
          description: widget.description,
          addressText: widget.addressText,
          branchId: widget.branchId,
        ),
      );

    _listenDeepLinks();
  }

  void _listenDeepLinks() {
    _linkSub = _appLinks.uriLinkStream.listen((uri) {
      if (!mounted) return;

      if (uri.host == 'payment-success') {
        _verificationTriggered = true;
        _paymentBloc.add(const PaymentVerifyRequested());
      }

      if (uri.host == 'payment-failed') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                PaymentFailedPage(reason: context.l10n.paymentRejected),
          ),
        );
      }
    });
  }

  /// Detect returning from browser
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_paymentPageOpened && !_verificationTriggered) {
        _verificationTriggered = true;
        _paymentBloc.add(const PaymentVerifyRequested());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSub?.cancel();
    _paymentBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocProvider.value(
      value: _paymentBloc,
      child: BlocConsumer<PaymentBloc, PaymentState>(
        listenWhen: (p, n) => p.step != n.step || p.paymentUrl != n.paymentUrl,
        listener: (context, state) async {
          /// OPEN PAYMENT PAGE IN BROWSER
          if (state.step == PaymentStep.openingPayment &&
              state.paymentUrl != null) {
            try {
              _paymentPageOpened = true;

              await PaymentLauncher.openPaymentPage(state.paymentUrl!);
            } catch (e) {
              if (!context.mounted) return;

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => PaymentFailedPage(
                    reason: context.l10n.openPaymentPageFailed,
                  ),
                ),
              );
            }
            return;
          }

          /// SUCCESS PAGE
          if (state.step == PaymentStep.success && state.orderId != null) {
            CartBloc? cartBloc;
            try {
              cartBloc = context.read<CartBloc>();
            } catch (_) {}

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => PaymentSuccessPage(
                  orderId: state.orderId!,
                  total: state.amount,
                ),
              ),
            );

            cartBloc?.add(const CartRefreshed());
          }

          /// FAILURE PAGE
          if (state.step == PaymentStep.failed && state.error != null) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => PaymentFailedPage(reason: state.error),
              ),
            );
          }
        },
        builder: (context, state) {
          final isBusy =
              state.loading ||
              state.step == PaymentStep.creatingOrder ||
              state.step == PaymentStep.openingPayment ||
              state.step == PaymentStep.verifyingPayment;

          return Scaffold(
            appBar: AppBar(title: Text(l10n.onlinePayment)),
            body: SafeSwitcher(
              duration: Motion.slow,
              child: isBusy
                  ? _ProcessingView(
                      key: const ValueKey('busy'),
                      step: state.step,
                    )
                  : _PaymentDetails(
                      key: const ValueKey('details'),
                      state: state,
                      addressText: widget.addressText,
                    ),
            ),
            bottomNavigationBar: isBusy
                ? null
                : _PayBar(
                    amount: state.amount,
                    enabled: !state.loading,
                    onPay: () => context.read<PaymentBloc>().add(
                      const PaymentPayPressed(),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

/// The cart, if this page was opened from it (tests and deep links may not
/// provide one).
CartState? _cartOf(BuildContext context) {
  try {
    return context.watch<CartBloc>().state;
  } catch (_) {
    return null;
  }
}

class _PaymentDetails extends StatelessWidget {
  final PaymentState state;
  final String? addressText;

  const _PaymentDetails({super.key, required this.state, this.addressText});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cart = _cartOf(context);
    final hasItems = cart != null && cart.items.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        FadeSlideIn(
          child: _AmountHero(amount: state.amount, address: addressText),
        ),
        if (hasItems) ...[
          const SizedBox(height: 14),
          FadeSlideIn(index: 1, child: _OrderSummary(cart: cart)),
        ],
        const SizedBox(height: 20),
        FadeSlideIn(
          index: 2,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 10),
            child: Text(
              l10n.payMethodTitle,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const FadeSlideIn(index: 3, child: _MethodCard()),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 4,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.verified_user_outlined,
                  size: 17,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.paySecureNote,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Big amount to pay, counting up once, with the pickup branch under it.
class _AmountHero extends StatelessWidget {
  final double amount;
  final String? address;

  const _AmountHero({required this.amount, this.address});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.30)),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            Color.alphaBlend(
              AppColors.accent.withValues(alpha: 0.18),
              AppColors.card,
            ),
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
                Icons.receipt_long_rounded,
                size: 18,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.amountDue,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: amount),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text(
                money(v.roundToDouble()),
                textDirection: TextDirection.ltr,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
          if (address != null && address!.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.storefront_rounded,
                    size: 16,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.pickupAt(address!),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  final CartState cart;
  const _OrderSummary({required this.cart});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = cart.items;
    final count = items.fold<int>(0, (s, i) => s + i.qty);
    final names = items.map((i) => '${i.qty}× ${i.item.name}').join(', ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.orderComposition,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ItemThumbs(images: [for (final i in items) i.item.image]),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  names,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          _row(l10n.orderSum, money(cart.subtotal)),
          if (cart.discount > 0)
            _row(
              cart.promoCode != null
                  ? '${l10n.discount} · ${cart.promoCode}'
                  : l10n.discount,
              money(cart.discount, sign: '−'),
              color: AppColors.success,
            ),
          if (cart.pointsDiscount > 0)
            _row(
              l10n.pointsRedeemed(cart.appliedPoints ?? 0),
              money(cart.pointsDiscount, sign: '−'),
              color: AppColors.success,
            ),
          const SizedBox(height: 4),
          _row(l10n.total, money(cart.total), bold: true),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: bold ? AppColors.text : AppColors.textMuted,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                fontSize: bold ? 15 : 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: color ?? AppColors.text,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemThumbs extends StatelessWidget {
  final List<String> images;
  const _ItemThumbs({required this.images});

  static const _size = 40.0;
  static const _step = 26.0;

  @override
  Widget build(BuildContext context) {
    final shown = images.take(3).toList();
    final more = images.length - shown.length;
    final count = shown.length + (more > 0 ? 1 : 0);
    return SizedBox(
      width: _size + (count - 1) * _step,
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            PositionedDirectional(
              start: i * _step,
              child: _circle(AppImage(shown[i], width: _size, height: _size)),
            ),
          if (more > 0)
            PositionedDirectional(
              start: shown.length * _step,
              child: _circle(
                Container(
                  color: AppColors.surface,
                  alignment: Alignment.center,
                  child: Text(
                    '+$more',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _circle(Widget child) => Container(
    width: _size,
    height: _size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.card, width: 2),
    ),
    child: ClipOval(child: child),
  );
}

/// The only method for now: online bank card (shown selected).
class _MethodCard extends StatelessWidget {
  const _MethodCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          AppColors.accent.withValues(alpha: 0.08),
          AppColors.surface,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.7),
          width: 1.4,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.accent,
            ),
            child: const Icon(
              Icons.credit_card_rounded,
              color: AppColors.background,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.payOnlineCard,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.onlineCardHint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 16,
              color: AppColors.background,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayBar extends StatelessWidget {
  final double amount;
  final bool enabled;
  final VoidCallback onPay;

  const _PayBar({
    required this.amount,
    required this.enabled,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: PressableScale(
            enabled: enabled,
            child: SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: enabled ? onPay : null,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_rounded, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${l10n.payOrder} · ${money(amount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown while the order is created / the bank page opens / we verify.
class _ProcessingView extends StatelessWidget {
  final PaymentStep step;
  const _ProcessingView({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (index, icon, text) = switch (step) {
      PaymentStep.openingPayment => (
        1,
        Icons.open_in_new_rounded,
        l10n.payStepOpening,
      ),
      PaymentStep.verifyingPayment => (
        2,
        Icons.verified_user_outlined,
        l10n.payStepVerifying,
      ),
      _ => (0, Icons.receipt_long_rounded, l10n.payStepCreating),
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 112,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const SizedBox.expand(
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.accent,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accent.withValues(alpha: 0.12),
                    ),
                    child: SafeSwitcher(
                      duration: Motion.normal,
                      transitionBuilder: (child, a) =>
                          ScaleTransition(scale: a, child: child),
                      child: Icon(
                        icon,
                        key: ValueKey(icon),
                        size: 36,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SafeSwitcher(
              duration: Motion.normal,
              child: Text(
                text,
                key: ValueKey(text),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.payKeepOpen,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: Motion.slow,
                    curve: Motion.curve,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == index ? 28 : 10,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i <= index ? AppColors.accent : AppColors.border,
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
