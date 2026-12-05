import 'package:animated_flip_counter/animated_flip_counter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../theme/app_animations.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';
import 'coin_fly_overlay.dart';
import 'game_artwork.dart';

/// Top-right stacked 3-row CurrencyBar: Coins, Diamonds, Keys — each isolated
/// in its own [RepaintBoundary] and scoped via Riverpod `.select` so only the
/// changed counter rebuilds.
class CurrencyBar extends ConsumerStatefulWidget {
  const CurrencyBar({
    super.key,
    this.coinIconKey,
    this.gemIconKey,
    this.keyIconKey,
  });

  final GlobalKey? coinIconKey;
  final GlobalKey? gemIconKey;
  final GlobalKey? keyIconKey;

  @override
  ConsumerState<CurrencyBar> createState() => _CurrencyBarState();
}

class _CurrencyBarState extends ConsumerState<CurrencyBar>
    with TickerProviderStateMixin {
  final GlobalKey _fallbackCoinKey = GlobalKey();
  final GlobalKey _fallbackGemKey = GlobalKey();
  final GlobalKey _fallbackKeyIconKey = GlobalKey();

  late final AnimationController _coinPop;
  late final AnimationController _gemPop;
  late final AnimationController _keyPop;

  GlobalKey get _coinKey => widget.coinIconKey ?? _fallbackCoinKey;
  GlobalKey get _gemKey => widget.gemIconKey ?? _fallbackGemKey;
  GlobalKey get _keyKey => widget.keyIconKey ?? _fallbackKeyIconKey;

  @override
  void initState() {
    super.initState();
    const popDur = Duration(milliseconds: 220);
    _coinPop = AnimationController(vsync: this, duration: popDur);
    _gemPop = AnimationController(vsync: this, duration: popDur);
    _keyPop = AnimationController(vsync: this, duration: popDur);

    _registerTargets();
  }

  @override
  void didUpdateWidget(covariant CurrencyBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _registerTargets();
  }

  void _registerTargets() {
    CurrencyBarTargets.activeCoinKey = _coinKey;
    CurrencyBarTargets.activeGemKey = _gemKey;
    CurrencyBarTargets.activeKeyIconKey = _keyKey;
    CurrencyBarTargets.onCoinArrived = () => _triggerPop(_coinPop);
    CurrencyBarTargets.onGemArrived = () => _triggerPop(_gemPop);
    CurrencyBarTargets.onKeyArrived = () => _triggerPop(_keyPop);
  }

  @override
  void dispose() {
    if (CurrencyBarTargets.activeCoinKey == _coinKey) {
      CurrencyBarTargets.activeCoinKey = null;
      CurrencyBarTargets.activeGemKey = null;
      CurrencyBarTargets.activeKeyIconKey = null;
      CurrencyBarTargets.onCoinArrived = null;
      CurrencyBarTargets.onGemArrived = null;
      CurrencyBarTargets.onKeyArrived = null;
    }
    _coinPop.dispose();
    _gemPop.dispose();
    _keyPop.dispose();
    super.dispose();
  }

  void _triggerPop(AnimationController controller) {
    if (!mounted) return;
    final reduce = AppAnimations.reduceMotion(context);
    controller.duration = Duration(milliseconds: reduce ? 130 : 220);
    controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _CoinsCurrencyRow(
          iconKey: _coinKey,
          popController: _coinPop,
          onIncrease: () => _triggerPop(_coinPop),
        ),
        const SizedBox(height: 2),
        _GemsCurrencyRow(
          iconKey: _gemKey,
          popController: _gemPop,
          onIncrease: () => _triggerPop(_gemPop),
        ),
        const SizedBox(height: 2),
        _KeysCurrencyRow(
          iconKey: _keyKey,
          popController: _keyPop,
          onIncrease: () => _triggerPop(_keyPop),
        ),
      ],
    );
  }
}

class _CoinsCurrencyRow extends ConsumerStatefulWidget {
  const _CoinsCurrencyRow({
    required this.iconKey,
    required this.popController,
    required this.onIncrease,
  });

  final GlobalKey iconKey;
  final AnimationController popController;
  final VoidCallback onIncrease;

  @override
  ConsumerState<_CoinsCurrencyRow> createState() => _CoinsCurrencyRowState();
}

class _CoinsCurrencyRowState extends ConsumerState<_CoinsCurrencyRow> {
  int? _prev;

  @override
  Widget build(BuildContext context) {
    final coins = ref.watch(storageProvider.select((s) => s.coins));
    if (_prev != null && coins > _prev!) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onIncrease();
          AudioService.instance.playSfx('coin_count');
        }
      });
    }
    _prev = coins;

    final iconSz = AppSizes.currencyIcon(context);
    return _CurrencyStatRow(
      value: coins,
      iconKey: widget.iconKey,
      popController: widget.popController,
      icon: CoinIcon(size: iconSz),
    );
  }
}

class _GemsCurrencyRow extends ConsumerStatefulWidget {
  const _GemsCurrencyRow({
    required this.iconKey,
    required this.popController,
    required this.onIncrease,
  });

  final GlobalKey iconKey;
  final AnimationController popController;
  final VoidCallback onIncrease;

  @override
  ConsumerState<_GemsCurrencyRow> createState() => _GemsCurrencyRowState();
}

class _GemsCurrencyRowState extends ConsumerState<_GemsCurrencyRow> {
  int? _prev;

  @override
  Widget build(BuildContext context) {
    final gems = ref.watch(storageProvider.select((s) => s.gems));
    if (_prev != null && gems > _prev!) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onIncrease();
          AudioService.instance.playSfx('coin_count');
        }
      });
    }
    _prev = gems;

    final iconSz = AppSizes.currencyIcon(context);
    return _CurrencyStatRow(
      value: gems,
      iconKey: widget.iconKey,
      popController: widget.popController,
      icon: GemIcon(size: iconSz),
    );
  }
}

class _KeysCurrencyRow extends ConsumerStatefulWidget {
  const _KeysCurrencyRow({
    required this.iconKey,
    required this.popController,
    required this.onIncrease,
  });

  final GlobalKey iconKey;
  final AnimationController popController;
  final VoidCallback onIncrease;

  @override
  ConsumerState<_KeysCurrencyRow> createState() => _KeysCurrencyRowState();
}

class _KeysCurrencyRowState extends ConsumerState<_KeysCurrencyRow> {
  int? _prev;

  @override
  Widget build(BuildContext context) {
    final keys = ref.watch(storageProvider.select((s) => s.keys));
    if (_prev != null && keys > _prev!) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onIncrease();
      });
    }
    _prev = keys;

    final iconSz = AppSizes.currencyIcon(context);
    return _CurrencyStatRow(
      value: keys,
      iconKey: widget.iconKey,
      popController: widget.popController,
      icon: KeyIcon(size: iconSz),
    );
  }
}

class _CurrencyStatRow extends StatelessWidget {
  const _CurrencyStatRow({
    required this.value,
    required this.iconKey,
    required this.popController,
    required this.icon,
  });

  final int value;
  final GlobalKey iconKey;
  final AnimationController popController;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.32), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.32, end: 1.0), weight: 55),
    ]).animate(CurvedAnimation(parent: popController, curve: Curves.easeOut));

    return RepaintBoundary(
      child: MediaQuery.withNoTextScaling(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedFlipCounter(
              value: value,
              duration:
                  AppAnimations.simplified(context, AppDurations.coinCount),
              textStyle: AppTextStyles.topCurrency.copyWith(
                fontSize: AppSizes.currencyNumberFont(context),
              ),
            ),
            const SizedBox(width: 4),
            ScaleTransition(
              scale: scaleAnim,
              child: KeyedSubtree(key: iconKey, child: icon),
            ),
          ],
        ),
      ),
    );
  }
}
