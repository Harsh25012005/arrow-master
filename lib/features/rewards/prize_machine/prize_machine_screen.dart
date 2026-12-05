import 'dart:async';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/ad_service.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/services/performance_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_animations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/chest_widget.dart';
import '../../../core/widgets/coin_fly_overlay.dart';
import '../../../core/widgets/game_artwork.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/ribbon_painter.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../l10n/l10n_ext.dart';
import '../../dialogs/prize_claimed_dialog.dart';

/// Screen 6 & Screen 7 — Prize Machine:
/// - Locked state with `"X / 3 keys"` and `"PLAY LEVELS"` button when player has
///   fewer than 3 keys and no active mid-round state.
/// - With 3+ keys, opens a persistent 3-pick round (`PrizeRoundState`) where
///   ONE tap flips ONLY the tapped chest for 1 key, leaving others closed until
///   the 3rd pick completes.
/// - Immediately flies each pick's coins/gems to CurrencyBar.
/// - After 3rd pick, softly reveals remaining chests and shows the summary
///   `PRIZE CLAIMED` dialog with optional `GET X3` coin multiplier.
class PrizeMachineScreen extends ConsumerStatefulWidget {
  const PrizeMachineScreen({super.key});

  @override
  ConsumerState<PrizeMachineScreen> createState() => _PrizeMachineScreenState();
}

class _PrizeMachineScreenState extends ConsumerState<PrizeMachineScreen> {
  static const int _keysRequired = 3;
  static const List<({int coins, int weight})> _weightedCoins = [
    (coins: 10, weight: 28),
    (coins: 20, weight: 30),
    (coins: 30, weight: 22),
    (coins: 50, weight: 13),
    (coins: 70, weight: 7),
  ];

  final math.Random _rng = math.Random();
  final GlobalKey _coinTargetKey = GlobalKey();
  final GlobalKey _gemTargetKey = GlobalKey();
  final GlobalKey _keyTargetKey = GlobalKey();
  final List<GlobalKey> _cellKeys = List.generate(9, (_) => GlobalKey());
  late final ConfettiController _jackpotConfetti;

  final Map<int, ({int coins, int gems})> _previewRevealed =
      <int, ({int coins, int gems})>{};
  PrizeRoundState? _completingRound;
  int? _openingIndex;
  bool _diamondWonThisRound = false;
  bool _roundInitializing = false;

  @override
  void initState() {
    super.initState();
    _jackpotConfetti = ConfettiController(
      duration: const Duration(milliseconds: 1200),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.prizeLoop);
      _ensureActiveRoundIfEligible();
    });
  }

  @override
  void dispose() {
    _jackpotConfetti.dispose();
    super.dispose();
  }

  int _rollWeightedCoins() {
    final total = _weightedCoins.fold<int>(0, (s, p) => s + p.weight);
    var roll = _rng.nextInt(total);
    for (final p in _weightedCoins) {
      roll -= p.weight;
      if (roll < 0) return p.coins;
    }
    return 20;
  }

  Future<void> _ensureActiveRoundIfEligible() async {
    if (!mounted || _roundInitializing) return;
    final progress = ref.read(storageProvider);
    final existing = progress.prizeRound;
    if (existing != null && existing.picksRemaining > 0) {
      if (existing.openedIndices.contains(existing.diamondIndex)) {
        setState(() => _diamondWonThisRound = true);
      }
      return;
    }

    if (progress.keys >= _keysRequired) {
      await _startFreshRound();
    }
  }

  Future<void> _startFreshRound() async {
    _roundInitializing = true;
    try {
      final diamondIdx = _rng.nextInt(9);
      final diamondGems = 10 + 5 * _rng.nextInt(4);
      final coins = List<int>.generate(9, (_) => _rollWeightedCoins());
      final fresh = PrizeRoundState(
        diamondIndex: diamondIdx,
        diamondGems: diamondGems,
        slotCoins: coins,
        openedIndices: const <int>{},
        picksRemaining: _keysRequired,
      );
      await ref.read(storageProvider.notifier).savePrizeRound(fresh);
      if (mounted) {
        setState(() {
          _previewRevealed.clear();
          _openingIndex = null;
          _diamondWonThisRound = false;
        });
      }
    } finally {
      _roundInitializing = false;
    }
  }

  ({int coins, int gems}) _rewardForSlot(PrizeRoundState round, int index) {
    if (index == round.diamondIndex) {
      return (coins: 0, gems: round.diamondGems);
    }
    final c = (index >= 0 && index < round.slotCoins.length)
        ? round.slotCoins[index]
        : 20;
    return (coins: c, gems: 0);
  }

  Future<void> _onTapChest(int index) async {
    if (_openingIndex != null ||
        _completingRound != null ||
        _previewRevealed.isNotEmpty) {
      return;
    }
    final progress = ref.read(storageProvider);
    final round = progress.prizeRound;
    if (round == null || round.picksRemaining <= 0) return;
    if (round.openedIndices.contains(index)) return;
    if (progress.keys <= 0) {
      AudioService.instance.playSfx('arrow_blocked');
      HapticService.instance.light();
      return;
    }

    final storage = ref.read(storageProvider.notifier);
    final spent = await storage.consumeKey();
    if (!spent || !mounted) return;

    final reward = _rewardForSlot(round, index);
    final isDiamond = reward.gems > 0;
    final nextOpened = <int>{...round.openedIndices, index};
    final nextPicks = round.picksRemaining - 1;
    final nextCoinsTotal = round.roundCoinsWon + reward.coins;
    final nextGemsTotal = round.roundGemsWon + reward.gems;

    final updatedRound = round.copyWith(
      openedIndices: nextOpened,
      picksRemaining: nextPicks,
      roundCoinsWon: nextCoinsTotal,
      roundGemsWon: nextGemsTotal,
    );

    setState(() {
      _openingIndex = index;
      if (nextPicks == 0) {
        // Keep the active round snapshot visible on-screen while the 3rd chest
        // shakes, flips open, and rewards coins/gems before showing summary.
        _completingRound = round;
      }
    });
    HapticService.instance.medium();
    AudioService.instance.playSfx('chest_open');

    await Future<void>.delayed(AppDurations.chestShake);
    if (!mounted) return;

    if (isDiamond) {
      AudioService.instance.playBigPrize();
      HapticService.instance.heavy();
      _jackpotConfetti.play();
      await storage.addGems(reward.gems);
    } else {
      await storage.addCoins(reward.coins);
    }

    // Update snapshot BEFORE clearing persistent storage so Pick 3 flips its own
    // chest cleanly in-place without flashing the Locked screen.
    if (mounted) {
      setState(() {
        _openingIndex = null;
        if (nextPicks == 0) {
          _completingRound = updatedRound;
        }
        if (isDiamond) _diamondWonThisRound = true;
      });
    }
    await storage.savePrizeRound(nextPicks > 0 ? updatedRound : null);
    if (!mounted) return;

    final origin =
        globalCenterOfKey(_cellKeys[index]) ??
        Offset(
          MediaQuery.sizeOf(context).width / 2,
          MediaQuery.sizeOf(context).height * 0.45,
        );

    if (isDiamond) {
      unawaited(
        launchGemFlyAnimation(
          context: context,
          sourceGlobalPosition: origin,
          targetKey: _gemTargetKey,
          gemCount: 6,
        ),
      );
    } else {
      unawaited(
        launchCoinFlyAnimation(
          context: context,
          sourceGlobalPosition: origin,
          targetKey: _coinTargetKey,
          coinCount: 5,
        ),
      );
    }

    // Do NOT reveal other chests after Pick 1 or Pick 2.
    if (nextPicks > 0) return;

    // Wait for 3rd chest's 3D flip + prize reveal before flipping remaining 6.
    await storage.recordPrizeRoundFinished(wonDiamond: nextGemsTotal > 0);
    AnalyticsService.instance.logPrizeRound(
      coinsWon: nextCoinsTotal,
      gemsWon: nextGemsTotal,
    );
    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (!mounted) return;

    setState(() {
      for (var i = 0; i < 9; i++) {
        if (!nextOpened.contains(i)) {
          _previewRevealed[i] = _rewardForSlot(updatedRound, i);
        }
      }
    });

    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (!mounted) return;

    final action = await showPrizeClaimedDialog(
      context: context,
      coins: nextCoinsTotal,
      gems: nextGemsTotal,
      onMultiplyCoinsAd: nextCoinsTotal > 0
          ? () => _watchAdMultiplyRoundCoins(nextCoinsTotal)
          : null,
    );
    if (!mounted) return;

    if (action == PrizeClaimedAction.backToHome) {
      context.go('/home');
      return;
    }

    // Check if player has 3+ keys for another round; else renders locked view.
    setState(() {
      _previewRevealed.clear();
      _completingRound = null;
    });
    if (ref.read(storageProvider).keys >= _keysRequired) {
      await _startFreshRound();
    }
  }

  Future<int?> _watchAdMultiplyRoundCoins(int baseCoins) async {
    if (baseCoins <= 0) return null;
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    final res = await AdService.instance.showRewardedAd(
      context,
      placement: AdPlacement.prizeMultiplyX3,
      bypassWhenRemoveAds: false,
    );
    if (!mounted) return null;
    if (res != AdShowStatus.rewarded) {
      if (res == AdShowStatus.notReady) {
        AdService.showNotReadyToast(context, context.l10n.adNotReadyToast);
      }
      return null;
    }
    final bonusCoins = baseCoins * 2;
    final tripled = baseCoins * 3;
    await ref.read(storageProvider.notifier).addCoins(bonusCoins);
    if (!mounted) return tripled;
    AudioService.instance.playSfx('reward_claimed');
    final size = MediaQuery.sizeOf(context);
    unawaited(
      launchCoinFlyAnimation(
        context: context,
        sourceGlobalPosition: Offset(size.width / 2, size.height * 0.56),
        targetKey: _coinTargetKey,
        coinCount: 7,
      ),
    );
    return tripled;
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storageProvider);
    final keysOwned = progress.keys;
    final round = _completingRound ?? progress.prizeRound;

    // Trigger round initialization reactively if 3+ keys arrived.
    if (round == null &&
        _completingRound == null &&
        _previewRevealed.isEmpty &&
        keysOwned >= _keysRequired &&
        !_roundInitializing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ensureActiveRoundIfEligible();
      });
    }

    final hasVisibleRound = round != null || _previewRevealed.isNotEmpty;
    final isLockedView = !hasVisibleRound && keysOwned < _keysRequired;
    final reduce = AppAnimations.reduceMotion(context);

    return ScreenScaffold(
      coinIconKey: _coinTargetKey,
      gemIconKey: _gemTargetKey,
      keyIconKey: _keyTargetKey,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (isLockedView) {
            return _LockedPrizeView(keysOwned: keysOwned);
          }

          final gridSize = (constraints.maxWidth - 44).clamp(220.0, 276.0);
          final picksLeft = round?.picksRemaining ?? 0;
          final openedSet = round?.openedIndices ?? const <int>{};

          return Stack(
            alignment: Alignment.topCenter,
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.prizeMachineTitle,
                        style: AppTextStyles.lilita(
                          fontSize: 21,
                          color: AppColors.purplePrizeLabel,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: _diamondWonThisRound
                              ? [
                                  BoxShadow(
                                    color: AppColors.goldKeyTop.withValues(
                                      alpha: 0.72,
                                    ),
                                    blurRadius: 16,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: CyanTicketBanner(
                          width: 178,
                          height: 40,
                          child: OutlinedArcadeText(
                            _diamondWonThisRound ? 'JACKPOT!' : 'TOP PRIZE',
                            style: AppTextStyles.bannerCyanLight,
                            strokeColor: AppColors.cyanBannerBorder,
                            strokeWidth: 3.0,
                            shadowColor: AppColors.cyanBannerBorder,
                            shadowOffset: const Offset(0, 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: gridSize,
                        decoration: BoxDecoration(
                          color: AppColors.purpleCardEdge,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.shadowDrop,
                              offset: Offset(0, 4),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Container(
                          width: gridSize,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: _diamondWonThisRound
                                  ? AppColors.goldKeyBottom
                                  : AppColors.purpleBorder,
                              width: 3,
                            ),
                          ),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 9,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                ),
                            itemBuilder: (context, index) {
                              final isOpenedByPlayer = openedSet.contains(
                                index,
                              );
                              final preview = _previewRevealed[index];
                              final isPreview =
                                  !isOpenedByPlayer && preview != null;
                              final revealed = isOpenedByPlayer || isPreview;

                              ({int coins, int gems})? prizeData;
                              if (isOpenedByPlayer && round != null) {
                                prizeData = _rewardForSlot(round, index);
                              } else if (isPreview) {
                                prizeData = preview;
                              }

                              return KeyedSubtree(
                                key: _cellKeys[index],
                                child: ChestWidget(
                                  revealed: revealed,
                                  coinAmount: prizeData?.coins ?? 0,
                                  gemAmount: prizeData?.gems ?? 0,
                                  isPreview: isPreview,
                                  isOpening: _openingIndex == index,
                                  idlePhase: (index * 0.11) % 1.0,
                                  dimmed: picksLeft <= 0 && !revealed,
                                  onTap: isOpenedByPlayer || picksLeft <= 0
                                      ? null
                                      : () => _onTapChest(index),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _RoundKeysPill(
                        picksRemaining: picksLeft,
                        keysOwned: keysOwned,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        picksLeft > 0
                            ? 'OPEN $picksLeft CHEST${picksLeft == 1 ? '' : 'S'}!'
                            : 'ROUND COMPLETE!',
                        style: AppTextStyles.lilita(
                          fontSize: 16,
                          color: AppColors.pinkHintText,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 60,
                child: IgnorePointer(
                  child: ValueListenableBuilder<bool>(
                    valueListenable:
                        PerformanceService.instance.lowPerformanceNotifier,
                    builder: (context, lowPerf, _) {
                      return ConfettiWidget(
                        confettiController: _jackpotConfetti,
                        blastDirectionality: BlastDirectionality.explosive,
                        emissionFrequency: 0.08,
                        numberOfParticles: (lowPerf || reduce) ? 10 : 22,
                        gravity: 0.25,
                        colors: const [
                          AppColors.goldKeyTop,
                          AppColors.pinkRibbonTop,
                          AppColors.cyanTileTop,
                          AppColors.purpleMedium,
                        ],
                      );
                    },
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

class _LockedPrizeView extends StatelessWidget {
  const _LockedPrizeView({required this.keysOwned});

  final int keysOwned;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PRIZE MACHINE',
              style: AppTextStyles.lilita(
                fontSize: 22,
                color: AppColors.purplePrizeLabel,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: 280,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.purpleBorder, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadowDrop,
                    offset: Offset(0, 4),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      const ChestArtwork(width: 78, height: 64),
                      Positioned(
                        right: -4,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.purpleDeep,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.white,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            size: 16,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _RoundKeysPill(
                    picksRemaining: keysOwned.clamp(0, 3),
                    keysOwned: keysOwned,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Collect 3 keys from puzzle levels to open the Prize Machine!',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.dialogBody,
                  ),
                  const SizedBox(height: 18),
                  GameButton(
                    label: 'PLAY LEVELS',
                    width: 204,
                    height: 46,
                    variant: GameButtonVariant.green,
                    onPressed: () => context.go('/worlds'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundKeysPill extends StatelessWidget {
  const _RoundKeysPill({required this.picksRemaining, required this.keysOwned});

  final int picksRemaining;
  final int keysOwned;

  @override
  Widget build(BuildContext context) {
    final activeCount = picksRemaining.clamp(0, 3);
    final animDur = AppAnimations.simplified(
      context,
      const Duration(milliseconds: 240),
      reduced: const Duration(milliseconds: 140),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.purpleKeysPill,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: AppColors.purpleChestTile,
            offset: Offset(0, 2.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...List.generate(3, (index) {
              final active = index < activeCount;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: AnimatedScale(
                  scale: active ? 1.0 : 0.72,
                  duration: animDur,
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: active ? 1.0 : 0.32,
                    duration: animDur,
                    child: KeyIcon(
                      size: AppSizes.keyBadgeIcon(context),
                      active: active,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(width: 4),
            Text(
              '$keysOwned / 3 keys',
              style: AppTextStyles.lilita(fontSize: 15, color: AppColors.white),
            ),
          ],
        ),
      ),
    );
  }
}
