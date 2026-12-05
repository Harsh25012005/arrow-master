import 'dart:async';

import 'package:flutter/material.dart';

import '../services/audio_service.dart';
import '../theme/app_animations.dart';
import 'game_artwork.dart';

/// Shared registry pointing to the most recently mounted [CurrencyBar] icons
/// so dialogs and overlays can fly rewards straight into the live top HUD.
abstract final class CurrencyBarTargets {
  static GlobalKey? activeCoinKey;
  static GlobalKey? activeGemKey;
  static GlobalKey? activeKeyIconKey;

  static VoidCallback? onCoinArrived;
  static VoidCallback? onGemArrived;
  static VoidCallback? onKeyArrived;

  static final Set<OverlayEntry> _activeEntries = <OverlayEntry>{};

  /// Cleanly removes any in-flight item overlays on route transitions/teardown.
  static void clearActiveFlyOverlays() {
    for (final entry in _activeEntries.toList()) {
      if (entry.mounted) entry.remove();
    }
    _activeEntries.clear();
  }
}

/// Resolves the global center of [key] if mounted and laid out.
Offset? globalCenterOfKey(GlobalKey? key) {
  final box = key?.currentContext?.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize || !box.attached) return null;
  return box.localToGlobal(box.size.center(Offset.zero));
}

Future<void> launchCoinFlyAnimation({
  required BuildContext context,
  Offset? sourceGlobalPosition,
  GlobalKey? sourceKey,
  GlobalKey? targetKey,
  int coinCount = 6,
  VoidCallback? onFirstLand,
  VoidCallback? onEachLand,
}) {
  return _launchItemFlyAnimation(
    context: context,
    sourceGlobalPosition: sourceGlobalPosition,
    sourceKey: sourceKey,
    targetKey: targetKey ?? CurrencyBarTargets.activeCoinKey,
    count: coinCount,
    itemSize: 22,
    sfxName: 'coin_collect',
    onFirstLand: onFirstLand,
    onEachLand: () {
      CurrencyBarTargets.onCoinArrived?.call();
      onEachLand?.call();
    },
    itemBuilder: () => const CoinIcon(size: 22),
  );
}

Future<void> launchGemFlyAnimation({
  required BuildContext context,
  Offset? sourceGlobalPosition,
  GlobalKey? sourceKey,
  GlobalKey? targetKey,
  int gemCount = 5,
  VoidCallback? onFirstLand,
  VoidCallback? onEachLand,
}) {
  return _launchItemFlyAnimation(
    context: context,
    sourceGlobalPosition: sourceGlobalPosition,
    sourceKey: sourceKey,
    targetKey: targetKey ?? CurrencyBarTargets.activeGemKey,
    count: gemCount,
    itemSize: 22,
    sfxName: 'coin_collect',
    onFirstLand: onFirstLand,
    onEachLand: () {
      CurrencyBarTargets.onGemArrived?.call();
      onEachLand?.call();
    },
    itemBuilder: () => const GemIcon(size: 22),
  );
}

Future<void> launchKeyFlyAnimation({
  required BuildContext context,
  Offset? sourceGlobalPosition,
  GlobalKey? sourceKey,
  GlobalKey? targetKey,
  VoidCallback? onLand,
}) {
  return _launchItemFlyAnimation(
    context: context,
    sourceGlobalPosition: sourceGlobalPosition,
    sourceKey: sourceKey,
    targetKey: targetKey ?? CurrencyBarTargets.activeKeyIconKey,
    count: 1,
    itemSize: 26,
    sfxName: null,
    onFirstLand: () {
      CurrencyBarTargets.onKeyArrived?.call();
      onLand?.call();
    },
    onEachLand: () => CurrencyBarTargets.onKeyArrived?.call(),
    itemBuilder: () => const KeyIcon(size: 26),
  );
}

Future<void> _launchItemFlyAnimation({
  required BuildContext context,
  Offset? sourceGlobalPosition,
  GlobalKey? sourceKey,
  GlobalKey? targetKey,
  required int count,
  required double itemSize,
  required Widget Function() itemBuilder,
  String? sfxName,
  VoidCallback? onFirstLand,
  VoidCallback? onEachLand,
}) async {
  final overlay =
      Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
  final resolvedTarget = globalCenterOfKey(targetKey);
  final resolvedSource =
      globalCenterOfKey(sourceKey) ?? sourceGlobalPosition;

  if (overlay == null || !overlay.mounted || resolvedTarget == null) {
    onFirstLand?.call();
    onEachLand?.call();
    return;
  }

  final mqSize = MediaQuery.maybeSizeOf(context) ?? const Size(390, 844);
  final start = resolvedSource ?? Offset(mqSize.width / 2, mqSize.height * 0.5);
  final reduced = AppAnimations.reduceMotion(context);
  final effectiveCount = reduced ? (count > 3 ? 3 : count) : count;

  final completer = Completer<void>();
  OverlayEntry? entry;

  void removeEntry() {
    final e = entry;
    entry = null;
    if (e != null) {
      CurrencyBarTargets._activeEntries.remove(e);
      if (e.mounted) e.remove();
    }
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  entry = OverlayEntry(
    builder: (ctx) => _ItemFlyLayer(
      key: const ValueKey<String>('item_fly_overlay'),
      source: start,
      target: resolvedTarget,
      count: effectiveCount,
      itemSize: itemSize,
      reducedMotion: reduced,
      itemBuilder: itemBuilder,
      onFirstLand: onFirstLand,
      onEachLand: onEachLand,
      onComplete: removeEntry,
    ),
  );

  CurrencyBarTargets._activeEntries.add(entry!);
  overlay.insert(entry!);
  if (sfxName != null) {
    AudioService.instance.playSfx(sfxName);
  }
  return completer.future;
}

class _ItemFlyLayer extends StatefulWidget {
  const _ItemFlyLayer({
    super.key,
    required this.source,
    required this.target,
    required this.count,
    required this.itemSize,
    required this.reducedMotion,
    required this.itemBuilder,
    required this.onComplete,
    this.onFirstLand,
    this.onEachLand,
  });

  final Offset source;
  final Offset target;
  final int count;
  final double itemSize;
  final bool reducedMotion;
  final Widget Function() itemBuilder;
  final VoidCallback onComplete;
  final VoidCallback? onFirstLand;
  final VoidCallback? onEachLand;

  @override
  State<_ItemFlyLayer> createState() => _ItemFlyLayerState();
}

class _ItemFlyLayerState extends State<_ItemFlyLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final Set<int> _landedItems = <int>{};
  bool _firstLandFired = false;

  @override
  void initState() {
    super.initState();
    final duration = widget.reducedMotion
        ? Duration(milliseconds: 220 + widget.count * 35)
        : AppDurations.coinFly + Duration(milliseconds: widget.count * 55);

    _controller = AnimationController(vsync: this, duration: duration)
      ..addListener(_checkItemLandings)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onComplete();
        }
      })
      ..forward();
  }

  void _checkItemLandings() {
    for (var i = 0; i < widget.count; i++) {
      if (_landedItems.contains(i)) continue;
      final endT = _endTFor(i);
      if (_controller.value >= endT - 0.04) {
        _landedItems.add(i);
        if (!_firstLandFired) {
          _firstLandFired = true;
          widget.onFirstLand?.call();
        }
        widget.onEachLand?.call();
      }
    }
  }

  double _startTFor(int i) =>
      widget.count <= 1 ? 0.0 : (i * 0.08).clamp(0.0, 0.42);

  double _endTFor(int i) =>
      (_startTFor(i) + (widget.count <= 1 ? 1.0 : 0.56)).clamp(0.0, 1.0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final half = widget.itemSize / 2;
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Stack(
              children: List.generate(widget.count, (i) {
                final startT = _startTFor(i);
                final endT = _endTFor(i);
                final localT = ((_controller.value - startT) / (endT - startT))
                    .clamp(0.0, 1.0);
                if (localT <= 0 || localT >= 1) {
                  return const SizedBox.shrink();
                }

                final curved = AppCurves.coinFlight.transform(localT);
                final ctrlOffset = Offset(
                  widget.count == 1
                      ? -36.0
                      : (i.isEven ? -46.0 : 40.0) +
                          (i - widget.count / 2) * 14,
                  -74.0,
                );
                final mid = Offset.lerp(widget.source, widget.target, 0.45)! +
                    ctrlOffset;
                final p1 = Offset.lerp(widget.source, mid, curved)!;
                final p2 = Offset.lerp(mid, widget.target, curved)!;
                final pos = Offset.lerp(p1, p2, curved)!;
                final scale = 0.8 + 0.35 * (1.0 - (curved - 0.3).abs());

                return Positioned(
                  left: pos.dx - half,
                  top: pos.dy - half,
                  child: Transform.scale(
                    scale: scale,
                    child: widget.itemBuilder(),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
