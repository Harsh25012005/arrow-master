import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/ad_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../../l10n/l10n_ext.dart';
import '../dialogs/simple_reward_dialog.dart';

enum SpinPrizeKind { coins, gems, key, booster }

class SpinPrize {
  const SpinPrize({
    required this.kind,
    required this.amount,
    required this.label,
    required this.color,
    required this.weight,
    this.booster,
  });

  final SpinPrizeKind kind;
  final int amount;
  final String label;
  final Color color;

  /// Relative chance of landing on this slice.
  final int weight;
  final BoosterKind? booster;
}

/// One free spin a day plus up to 3 more by watching ads. Prizes: coins,
/// gems, a golden key or boosters.
class SpinScreen extends ConsumerStatefulWidget {
  const SpinScreen({super.key, this.random});

  /// Injectable for tests.
  final math.Random? random;

  static const List<SpinPrize> prizes = <SpinPrize>[
    SpinPrize(
      kind: SpinPrizeKind.coins,
      amount: 50,
      label: '50\nCOINS',
      color: Color(0xFFFF6FD0),
      weight: 22,
    ),
    SpinPrize(
      kind: SpinPrizeKind.booster,
      amount: 1,
      label: 'SHIELD',
      color: Color(0xFF9A4AFE),
      weight: 12,
      booster: BoosterKind.shield,
    ),
    SpinPrize(
      kind: SpinPrizeKind.coins,
      amount: 100,
      label: '100\nCOINS',
      color: Color(0xFFFFC21A),
      weight: 16,
    ),
    SpinPrize(
      kind: SpinPrizeKind.gems,
      amount: 5,
      label: '5\nGEMS',
      color: Color(0xFF2EC5F0),
      weight: 14,
    ),
    SpinPrize(
      kind: SpinPrizeKind.booster,
      amount: 1,
      label: 'REMOVE',
      color: Color(0xFFFF6FD0),
      weight: 12,
      booster: BoosterKind.remove,
    ),
    SpinPrize(
      kind: SpinPrizeKind.coins,
      amount: 250,
      label: '250\nCOINS',
      color: Color(0xFF9A4AFE),
      weight: 6,
    ),
    SpinPrize(
      kind: SpinPrizeKind.booster,
      amount: 1,
      label: 'PATH',
      color: Color(0xFFFFC21A),
      weight: 10,
      booster: BoosterKind.path,
    ),
    SpinPrize(
      kind: SpinPrizeKind.key,
      amount: 1,
      label: '1\nKEY',
      color: Color(0xFF4EC407),
      weight: 8,
    ),
  ];

  /// Picks a prize index by weight.
  static int pickIndex(math.Random rnd) {
    final total = prizes.fold<int>(0, (s, p) => s + p.weight);
    var roll = rnd.nextInt(total);
    for (var i = 0; i < prizes.length; i++) {
      roll -= prizes[i].weight;
      if (roll < 0) return i;
    }
    return prizes.length - 1;
  }

  @override
  ConsumerState<SpinScreen> createState() => _SpinScreenState();
}

class _SpinScreenState extends ConsumerState<SpinScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final math.Random _rnd;
  double _from = 0;
  double _to = 0;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    _rnd = widget.random ?? math.Random();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.prizeLoop);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double get _angle =>
      _from + (_to - _from) * Curves.easeOutCubic.transform(_ctrl.value);

  Future<void> _spin({required bool viaAd}) async {
    if (_spinning) return;
    final extras = ref.read(extrasProvider.notifier);
    if (viaAd) {
      if (ref.read(extrasProvider).adSpinsLeftToday <= 0) return;
      final res = await AdService.instance.showRewardedAd(
        context,
        placement: AdPlacement.luckySpin,
        bypassWhenRemoveAds: false,
      );
      if (!mounted) return;
      if (res != AdShowStatus.rewarded) {
        if (res == AdShowStatus.notReady) {
          AdService.showNotReadyToast(context, context.l10n.adNotReadyToast);
        }
        return;
      }
      await extras.markAdSpinUsed();
    } else {
      if (!ref.read(extrasProvider).freeSpinAvailable) return;
      await extras.markFreeSpinUsed();
    }
    if (!mounted) return;

    final index = SpinScreen.pickIndex(_rnd);
    const seg = 2 * math.pi / 8;
    final current = _angle % (2 * math.pi);
    // Rotate so the chosen slice's centre ends under the top pointer.
    final targetMod = (2 * math.pi - (index + 0.5) * seg) % (2 * math.pi);
    var delta = targetMod - current;
    if (delta < 0) delta += 2 * math.pi;
    setState(() {
      _spinning = true;
      _from = current;
      _to = current + delta + 2 * math.pi * 5;
    });
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    await _ctrl.forward(from: 0);
    if (!mounted) return;
    await _grant(SpinScreen.prizes[index]);
    if (mounted) setState(() => _spinning = false);
  }

  Future<void> _grant(SpinPrize p) async {
    final storage = ref.read(storageProvider.notifier);
    switch (p.kind) {
      case SpinPrizeKind.coins:
        await storage.addCoins(p.amount);
      case SpinPrizeKind.gems:
        await storage.addGems(p.amount);
      case SpinPrizeKind.key:
        await storage.addKeys(p.amount);
      case SpinPrizeKind.booster:
        await ref
            .read(extrasProvider.notifier)
            .addBooster(p.booster!, p.amount);
    }
    if (!mounted) return;
    HapticService.instance.medium();
    final name = switch (p.kind) {
      SpinPrizeKind.coins => '+${p.amount} coins',
      SpinPrizeKind.gems => '+${p.amount} gems',
      SpinPrizeKind.key => '+${p.amount} golden key',
      SpinPrizeKind.booster => switch (p.booster!) {
        BoosterKind.remove => '+1 Remove Arrow booster',
        BoosterKind.shield => '+1 Shield booster',
        BoosterKind.path => '+1 Show Path booster',
      },
    };
    await showSimpleRewardDialog(
      context: context,
      title: 'YOU WON!',
      subLabel: 'LUCKY SPIN',
      artwork: Icon(_iconFor(p), size: 56, color: p.color),
      message: name,
    );
  }

  static IconData _iconFor(SpinPrize p) => switch (p.kind) {
    SpinPrizeKind.coins => Icons.monetization_on_rounded,
    SpinPrizeKind.gems => Icons.diamond_rounded,
    SpinPrizeKind.key => Icons.vpn_key_rounded,
    SpinPrizeKind.booster => switch (p.booster!) {
      BoosterKind.remove => Icons.auto_fix_high_rounded,
      BoosterKind.shield => Icons.shield_rounded,
      BoosterKind.path => Icons.route_rounded,
    },
  };

  @override
  Widget build(BuildContext context) {
    final extras = ref.watch(extrasProvider);
    final freeReady = extras.freeSpinAvailable;
    final adLeft = extras.adSpinsLeftToday;
    final size = MediaQuery.sizeOf(context);
    final wheel = math.min(size.width - 48, 320.0);

    return ScreenScaffold(
      edgeToEdgeBody: true,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () {
          if (_spinning) return;
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          children: [
            CyanTicketBanner(
              width: 220,
              height: 40,
              child: OutlinedArcadeText(
                'LUCKY SPIN',
                style: AppTextStyles.bannerCyanLight,
                strokeColor: AppColors.cyanBannerBorder,
                strokeWidth: 3.0,
                shadowColor: AppColors.cyanBannerBorder,
                shadowOffset: const Offset(0, 1.5),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: wheel,
              height: wheel + 18,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: 18,
                    child: AnimatedBuilder(
                      animation: _ctrl,
                      builder: (context, _) => Transform.rotate(
                        angle: _angle,
                        child: CustomPaint(
                          size: Size(wheel, wheel),
                          painter: _WheelPainter(SpinScreen.prizes),
                        ),
                      ),
                    ),
                  ),
                  const Positioned(top: 0, child: _Pointer()),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (freeReady)
              GameButton(
                label: _spinning ? 'SPINNING...' : 'FREE SPIN',
                width: 220,
                height: 50,
                fontSize: 20,
                variant: GameButtonVariant.green,
                pulse: !_spinning,
                enabled: !_spinning,
                onPressed: () => _spin(viaAd: false),
              )
            else
              GameButton(
                label: _spinning
                    ? 'SPINNING...'
                    : (adLeft > 0 ? 'WATCH AD TO SPIN' : 'COME BACK TOMORROW'),
                width: 250,
                height: 50,
                fontSize: 17,
                variant: adLeft > 0
                    ? GameButtonVariant.adPink
                    : GameButtonVariant.purple,
                icon: adLeft > 0 && !_spinning
                    ? const Icon(
                        Icons.ondemand_video_rounded,
                        color: AppColors.white,
                        size: 20,
                      )
                    : null,
                enabled: adLeft > 0 && !_spinning,
                onPressed: () => _spin(viaAd: true),
              ),
            const SizedBox(height: 10),
            Text(
              freeReady
                  ? '1 free spin every day • +$adLeft more with ads'
                  : 'Ad spins left today: $adLeft / ${ExtrasState.maxAdSpinsPerDay}',
              textAlign: TextAlign.center,
              style: AppTextStyles.dialogBody.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pointer extends StatelessWidget {
  const _Pointer();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(36, 40), painter: _PointerPainter());
  }
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(0, 3)),
      Paint()..color = const Color(0x40141B34),
    );
    canvas.drawPath(path, Paint()..color = AppColors.goldKeyTop);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.purplePrizeStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter(this.prizes);

  final List<SpinPrize> prizes;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final seg = 2 * math.pi / prizes.length;
    final rect = Rect.fromCircle(center: c, radius: r - 6);

    canvas.drawCircle(c, r, Paint()..color = AppColors.purpleDeep);
    for (var i = 0; i < prizes.length; i++) {
      final start = -math.pi / 2 + i * seg;
      canvas.drawArc(rect, start, seg, true, Paint()..color = prizes[i].color);
      canvas.drawArc(
        rect,
        start,
        seg,
        true,
        Paint()
          ..color = AppColors.white.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      // Label, rotated to read outward along the slice.
      final mid = start + seg / 2;
      canvas.save();
      canvas.translate(
        c.dx + math.cos(mid) * r * 0.64,
        c.dy + math.sin(mid) * r * 0.64,
      );
      canvas.rotate(mid + math.pi / 2);
      final tp = TextPainter(
        text: TextSpan(
          text: prizes[i].label,
          style: AppTextStyles.lilita(
            fontSize: r * 0.10,
            color: AppColors.white,
            height: 1.0,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    // Rim lights.
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r - 3),
        3,
        Paint()..color = i.isEven ? AppColors.goldKeyTop : AppColors.white,
      );
    }
    canvas.drawCircle(c, r * 0.16, Paint()..color = AppColors.white);
    canvas.drawCircle(
      c,
      r * 0.16,
      Paint()
        ..color = AppColors.purplePrizeStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) => false;
}
