import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/ad_service.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/achievement_toast.dart';
import '../../core/widgets/coin_fly_overlay.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../dialogs/item_completed_dialog.dart';
import '../dialogs/leave_game_dialog.dart';
import '../dialogs/level_complete_dialog.dart';
import '../dialogs/level_failed_dialog.dart';
import '../dialogs/paused_dialog.dart';
import '../dialogs/restart_level_dialog.dart';
import '../dialogs/simple_reward_dialog.dart';
import '../friend/friend_code.dart';
import '../shop/cosmetics_catalog.dart';
import '../shop/shop_catalog.dart';
import '../../l10n/l10n_ext.dart';
import 'controllers/game_controller.dart';
import 'data/event_catalog.dart';
import 'data/world_catalog.dart';
import 'models/arrow_puzzle_models.dart';
import 'models/level_display_info.dart';
import 'widgets/board_background.dart';
import 'widgets/game_hud_widgets.dart';
import 'widgets/puzzle_board.dart';

/// Screen 3 — Game (`3 - Game`): Home button top-left, dynamic animated hearts
/// top-center, CurrencyBar top-right, full edge-to-edge pan/zoom masked board,
/// adaptive "Need help?" assist, 10s idle watch-ad Hint banner, revive support,
/// and Hint/Undo/Restart controls across Normal (classic rectangular), World
/// (1,040 shaped levels), and Daily Puzzle modes.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({
    super.key,
    required this.levelNumber,
    this.isDaily = false,
    this.mode = GameMode.normal,
    this.dailyDate,
    this.friendCode,
  });

  final int levelNumber;
  final bool isDaily;
  final GameMode mode;

  /// Calendar day for a Daily Puzzle (defaults to today).
  final DateTime? dailyDate;

  /// Set when playing a friend's shared board to beat their time.
  final FriendChallengeCode? friendCode;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GlobalKey _coinTargetKey = GlobalKey();
  final GlobalKey _keyTargetKey = GlobalKey();
  final GlobalKey _boardStackKey = GlobalKey();

  /// Tutorial: hide the coach for the rest of this level.
  bool _tutorialSkipped = false;
  int _tutorialSeenBlockedNonce = 0;
  DateTime? _tutorialBlockedTipUntil;
  bool _tutorialPointerRetry = false;

  final GlobalKey<PuzzleBoardState> _puzzleBoardKey =
      GlobalKey<PuzzleBoardState>();
  late final AnimationController _screenShakeController;

  bool _dialogOpen = false;
  int _lastHeartNonce = 0;
  int _lastKeyCollectNonce = 0;

  Timer? _idleTimer;
  Timer? _loadingShimmerTimer;
  bool _showLoadingShimmer = false;
  bool _showIdleHintBanner = false;
  bool _watchingAdHint = false;

  /// "Remove Arrow" booster armed: the next tapped arrow is cleared.
  bool _removeMode = false;

  GameMode get _effectiveMode => widget.isDaily ? GameMode.daily : widget.mode;

  void _startLoad() {
    _showLoadingShimmer = false;
    _loadingShimmerTimer?.cancel();
    _loadingShimmerTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _showLoadingShimmer = true);
    });
    final mode = _effectiveMode;
    ref
        .read(gameControllerProvider.notifier)
        .loadLevel(
          widget.levelNumber,
          mode: mode,
          isDaily: widget.isDaily,
          dailyDate: widget.dailyDate,
          difficultyOverride: widget.friendCode?.difficulty,
          friendChallenge: widget.friendCode != null,
        );
    if (mode == GameMode.world && widget.friendCode == null) {
      unawaited(
        ref
            .read(storageProvider.notifier)
            .setLastCategoryIndex(
              CategoryCatalog.categoryForLevel(widget.levelNumber).index,
            ),
      );
    }
    _resetIdleTimer();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _screenShakeController = AnimationController(
      vsync: this,
      duration: AppDurations.screenShake,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AudioService.instance.enterGameplay();
      _startLoad();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(
        ref.read(gameControllerProvider.notifier).flushSessionIfPlaying(),
      );
    }
  }

  @override
  void didUpdateWidget(covariant GameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.levelNumber != widget.levelNumber ||
        oldWidget.isDaily != widget.isDaily ||
        oldWidget.dailyDate != widget.dailyDate ||
        oldWidget.mode != widget.mode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startLoad();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
    _loadingShimmerTimer?.cancel();
    _screenShakeController.dispose();
    super.dispose();
  }

  void _resetIdleTimer({bool hideBanner = true}) {
    _idleTimer?.cancel();
    if (hideBanner && _showIdleHintBanner && mounted) {
      setState(() => _showIdleHintBanner = false);
    }
    _idleTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted || _dialogOpen) return;
      final gs = ref.read(gameControllerProvider).asData?.value;
      if (gs != null && gs.status == GameStatus.playing) {
        setState(() => _showIdleHintBanner = true);
      }
    });
  }

  Future<void> _watchAdForFreeHint() async {
    if (_watchingAdHint || _dialogOpen) return;
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    setState(() => _watchingAdHint = true);
    final res = await AdService.instance.showRewardedAd(
      context,
      placement: AdPlacement.freeHint,
      bypassWhenRemoveAds: false,
    );
    if (!mounted) return;

    if (res != AdShowStatus.rewarded) {
      setState(() => _watchingAdHint = false);
      if (res == AdShowStatus.notReady) {
        AdService.showNotReadyToast(context, context.l10n.adNotReadyToast);
      }
      return;
    }

    ref.read(gameControllerProvider.notifier).useFreeAdHint();
    setState(() {
      _watchingAdHint = false;
      _showIdleHintBanner = false;
    });
    _resetIdleTimer(hideBanner: false);
  }

  LevelDisplayInfo get _levelInfo => LevelDisplayInfo.resolve(
    levelNumber: widget.levelNumber,
    mode: _effectiveMode,
    isDaily: widget.isDaily,
    dailyDate: widget.dailyDate,
  );

  Future<void> _handleHomeOrBack() async {
    if (_dialogOpen) return;
    _idleTimer?.cancel();
    _dialogOpen = true;
    final action = await showPausedDialog(
      context,
      levelLabel: _levelInfo.primaryLabel,
    );
    _dialogOpen = false;
    if (!mounted) return;
    if (action == null) {
      _resetIdleTimer(hideBanner: false);
      return;
    }

    switch (action) {
      case PausedAction.resume:
        _resetIdleTimer(hideBanner: false);
      case PausedAction.restart:
        await _confirmRestart();
      case PausedAction.leave:
        await _confirmLeave();
    }
  }

  Future<void> _confirmRestart() async {
    if (_dialogOpen) return;
    final mustConfirm = ref.read(storageProvider).confirmRestart;
    if (!mustConfirm) {
      await ref.read(gameControllerProvider.notifier).restartLevel();
      _resetIdleTimer();
      return;
    }
    _dialogOpen = true;
    final confirmed = await showRestartLevelDialog(
      context,
      levelLabel: _levelInfo.primaryLabel,
    );
    _dialogOpen = false;
    if (confirmed == true && mounted) {
      await ref.read(gameControllerProvider.notifier).restartLevel();
      _resetIdleTimer();
    } else if (mounted) {
      _resetIdleTimer(hideBanner: false);
    }
  }

  Future<void> _confirmLeave() async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final confirmed = await showLeaveGameDialog(
      context,
      levelLabel: _levelInfo.primaryLabel,
    );
    _dialogOpen = false;
    if (confirmed == true && mounted) {
      // Save on pause/leave unless user explicitly quits
      await ref.read(gameControllerProvider.notifier).quitLevel();
      if (mounted) context.go('/home');
    } else if (mounted) {
      _resetIdleTimer(hideBanner: false);
    }
  }

  Future<void> _handleHint() async {
    _resetIdleTimer();
    final result = await ref.read(gameControllerProvider.notifier).useHint();
    if (!result.success && result.reason != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.reason!,
              style: AppTextStyles.lilita(fontSize: 15, color: AppColors.white),
            ),
            backgroundColor: AppColors.purplePrimary,
            duration: const Duration(milliseconds: 1400),
          ),
        );
    }
  }

  void _tryShowPendingAchievementToast() {
    if (!mounted || _dialogOpen) return;
    if (_puzzleBoardKey.currentState?.hasActiveMotion ?? false) return;
    final banner = ref.read(storageProvider).pendingAchievementBanner;
    if (banner == null) return;
    ref.read(storageProvider.notifier).clearAchievementBanner();
    showAchievementUnlockedToast(context, banner);
  }

  void _boosterSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            text,
            style: AppTextStyles.lilita(fontSize: 14, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1500),
        ),
      );
  }

  Future<void> _useBooster(BoosterKind kind, ExtrasState extras) async {
    _resetIdleTimer();
    final ctrl = ref.read(gameControllerProvider.notifier);
    if (extras.boosterCount(kind) <= 0) {
      AudioService.instance.playSfx('arrow_blocked');
      _boosterSnack(
        'No ${CosmeticsCatalog.booster(kind).name} left. Get more in Shop › Extras!',
      );
      return;
    }
    switch (kind) {
      case BoosterKind.remove:
        HapticService.instance.selection();
        AudioService.instance.playSfx('button_tap');
        setState(() => _removeMode = !_removeMode);
      case BoosterKind.shield:
        final ok = await ctrl.activateShield();
        if (!ok && mounted) {
          _boosterSnack('Shield is already on.');
        }
      case BoosterKind.path:
        final ok = await ctrl.useShowPath();
        if (!ok && mounted) _boosterSnack('No safe move to show right now.');
    }
  }

  /// Coach bubble (+ pointing hand on step 1) for the guided first level.
  List<Widget> _buildTutorialCoach(GameState gs) {
    final moves = gs.moveHistory.length;
    final total = gs.level.arrows.length;
    final blockedTip =
        _tutorialBlockedTipUntil != null &&
        DateTime.now().isBefore(_tutorialBlockedTipUntil!);
    final int step;
    final String text;
    if (blockedTip) {
      step = moves == 0 ? 1 : (gs.remainingArrows.length * 2 > total ? 2 : 3);
      text =
          'Blocked! Something is in its way. Normally that costs a heart, '
          'but not in this lesson.';
    } else if (moves == 0) {
      step = 1;
      text = 'Tap the glowing arrow to slide it off the board!';
    } else if (gs.remainingArrows.length * 2 > total) {
      step = 2;
      text =
          'Nice! An arrow can only leave if nothing blocks its way. '
          'Find the next free arrow.';
    } else {
      step = 3;
      text = 'Great! Clear every arrow to win. Stuck? Tap Hint.';
    }

    Offset? handPos;
    if (moves == 0 && !blockedTip && gs.hintArrowId != null) {
      final arrow = gs.remainingArrows
          .where((a) => a.id == gs.hintArrowId)
          .firstOrNull;
      final stackBox =
          _boardStackKey.currentContext?.findRenderObject() as RenderBox?;
      final global = arrow == null
          ? null
          : _puzzleBoardKey.currentState?.globalPositionForGridPoint(
              arrow.occupiedCells[arrow.occupiedCells.length ~/ 2],
            );
      if (global != null && stackBox != null && stackBox.attached) {
        handPos = stackBox.globalToLocal(global);
      } else if (!_tutorialPointerRetry) {
        _tutorialPointerRetry = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {});
        });
      }
    }

    final reduce = AppAnimations.reduceMotion(context);
    Widget hand = const Icon(
      Icons.touch_app_rounded,
      size: 46,
      color: AppColors.purplePrimary,
      shadows: [Shadow(color: Color(0x55FFFFFF), blurRadius: 6)],
    );
    if (!reduce) {
      hand = hand
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(
            begin: 0,
            end: 10,
            duration: const Duration(milliseconds: 600),
          );
    }

    return [
      Positioned(
        top: 6,
        left: 16,
        right: 16,
        child: _TutorialCoachBubble(
          key: const ValueKey('tutorial_coach'),
          step: step,
          text: text,
          blocked: blockedTip,
          onSkip: () {
            AnalyticsService.instance.logTutorialStep(
              step: step,
              action: 'skip',
            );
            ref.read(storageProvider.notifier).setTutorialCompleted(true);
            setState(() => _tutorialSkipped = true);
          },
        ),
      ),
      if (handPos != null)
        Positioned(
          left: handPos.dx - 14,
          top: handPos.dy + 4,
          child: IgnorePointer(child: hand),
        ),
    ];
  }

  /// Shows a rewarded ad and, if completed, pays [coins] again.
  Future<bool> _watchAdForDoubleCoins(int coins) async {
    final res = await AdService.instance.showRewardedAd(
      context,
      placement: AdPlacement.doubleCoins,
      bypassWhenRemoveAds: false,
    );
    if (res != AdShowStatus.rewarded) {
      if (res == AdShowStatus.notReady && mounted) {
        AdService.showNotReadyToast(context, context.l10n.adNotReadyToast);
      }
      return false;
    }
    await ref.read(storageProvider.notifier).addCoins(coins);
    return true;
  }

  Future<void> _onFriendWon(GameState state) async {
    final code = widget.friendCode!;
    final mine = ref
        .read(gameControllerProvider.notifier)
        .lastCompletedElapsedSec;
    final won = mine < code.seconds;
    final tie = mine == code.seconds;
    final myCode = FriendChallengeCode(
      mode: code.mode,
      level: code.level,
      difficulty: code.difficulty,
      seconds: mine,
      dailyDate: code.dailyDate,
    ).encode();
    await showSimpleRewardDialog(
      context: context,
      title: won ? 'YOU WIN!' : (tie ? 'TIE!' : 'SO CLOSE!'),
      subLabel: 'FRIEND CHALLENGE',
      artwork: Icon(
        won ? Icons.emoji_events_rounded : Icons.timer_rounded,
        size: 56,
        color: won ? AppColors.goldKeyBottom : AppColors.purplePrimary,
      ),
      message:
          'Your time: ${FriendChallengeCode.formatTime(mine)}\n'
          'Friend: ${FriendChallengeCode.formatTime(code.seconds)}\n\n'
          'Send back your code: $myCode',
      buttonLabel: 'OK',
      sound: won ? 'level_complete' : 'reward_claimed',
    );
  }

  Future<void> _onWon(GameState state) async {
    if (_dialogOpen) return;
    _idleTimer?.cancel();
    _dialogOpen = true;
    final controller = ref.read(gameControllerProvider.notifier);

    if (widget.friendCode != null) {
      await _onFriendWon(state);
      _dialogOpen = false;
      if (mounted) context.go('/challenge');
      return;
    }

    final progress = ref.read(storageProvider);
    final earnedCoins = state.earnedCoinReward;
    final earnedStars = state.earnedStars;
    final crowned = controller.lastWinCrowned;
    final eventDone = controller.lastWinCompletedEvent;
    final shareCode = FriendChallengeCode.supports(state.mode)
        ? FriendChallengeCode(
            mode: state.mode,
            level: state.level.levelNumber,
            difficulty: progress.difficulty,
            seconds: controller.lastCompletedElapsedSec,
            dailyDate: state.isDailyChallenge
                ? DateTime.tryParse(controller.currentDailyDateKey)
                : null,
          ).encode()
        : null;

    final ok = await showLevelCompleteDialog(
      context: context,
      levelNumber: state.level.levelNumber,
      mode: state.mode,
      isDaily: state.isDailyChallenge,
      score: state.score,
      coinReward: earnedCoins,
      stars: earnedStars,
      coinTargetKey: _coinTargetKey,
      onDoubleCoins: () => _watchAdForDoubleCoins(earnedCoins),
      friendCode: shareCode,
    );
    _dialogOpen = false;
    if (!mounted || ok != true) return;

    if (state.mode == GameMode.world &&
        CategoryCatalog.itemStageForLevel(state.level.levelNumber) ==
            CategoryCatalog.levelsPerItem) {
      await showItemCompletedDialog(
        context: context,
        item: CategoryCatalog.itemForLevel(state.level.levelNumber),
      );
      if (!mounted) return;
    }
    if (crowned) {
      final item = CategoryCatalog.itemForLevel(state.level.levelNumber);
      await showSimpleRewardDialog(
        context: context,
        title: 'CROWN EARNED',
        subLabel: item.name.toUpperCase(),
        artwork: const CrownArtwork(size: 64),
        message:
            'All 4 stages mastered with no hearts lost and no help!\n'
            '+${GameController.crownCoinReward} coins',
      );
      if (!mounted) return;
    }
    final doneEvent = EventCatalog.activeForLevelId(
      state.level.levelNumber,
      DateTime.now(),
    );
    if (eventDone && doneEvent != null) {
      await showSimpleRewardDialog(
        context: context,
        title: 'EVENT COMPLETE',
        subLabel: doneEvent.name.toUpperCase(),
        artwork: Icon(
          doneEvent.icon,
          size: 58,
          color: doneEvent.gradientBottom,
        ),
        message:
            'You cleared every ${doneEvent.name} shape!\n'
            '${doneEvent.rewardThemeName} arrows unlocked + '
            '${GameController.eventCompleteCoinReward} coins',
      );
      if (!mounted) return;
    }

    await AdService.instance.maybeShowInterstitialAfterWin(
      levelNumber: state.level.levelNumber,
      removeAds: progress.removeAds,
      isTutorial: false,
    );
    if (!mounted) return;

    if (state.isDailyChallenge) {
      context.go('/challenge');
    } else if (state.mode == GameMode.event) {
      final ev = EventCatalog.activeForLevelId(
        state.level.levelNumber,
        DateTime.now(),
      );
      final stage = EventCatalog.decode(state.level.levelNumber).n;
      if (ev == null || stage >= ev.levelCount) {
        context.go('/event');
      } else {
        context.go('/game/event/${ev.levelId(stage + 1)}');
      }
    } else if (state.mode == GameMode.normal) {
      final nextNormal = state.level.levelNumber + 1;
      if (nextNormal > WorldCatalog.totalLevels) {
        context.go('/home');
      } else {
        context.go('/game/$nextNormal');
      }
    } else {
      if (state.level.levelNumber >= WorldCatalog.totalLevels) {
        context.go('/worlds');
        return;
      }
      final stage = CategoryCatalog.itemStageForLevel(state.level.levelNumber);
      if (stage < CategoryCatalog.levelsPerItem) {
        context.go('/game/world/${state.level.levelNumber + 1}');
      } else {
        final nextLv = ref.read(storageProvider).nextCampaignLevel;
        if (nextLv == state.level.levelNumber) {
          context.go('/worlds');
        } else {
          context.go('/game/world/$nextLv');
        }
      }
    }
  }

  Future<void> _onFailed(GameState state) async {
    if (_dialogOpen) return;
    _idleTimer?.cancel();
    _dialogOpen = true;

    if (!AppAnimations.reduceMotion(context)) {
      await _screenShakeController.forward(from: 0);
    }
    if (!mounted) return;

    while (mounted) {
      final latestState =
          ref.read(gameControllerProvider).asData?.value ?? state;
      final playerGems = ref.read(storageProvider).gems;
      final canAd =
          latestState.adRevivesUsed < GameController.maxAdRevivesPerAttempt;
      final canGems =
          latestState.gemRevivesUsed < GameController.maxGemRevivesPerAttempt;

      final action = await showLevelFailedDialog(
        context: context,
        levelNumber: latestState.level.levelNumber,
        mode: latestState.mode,
        isDaily: latestState.isDailyChallenge,
        score: latestState.score,
        playerGems: playerGems,
        reviveGemCost: GameController.reviveGemCost,
        canAdRevive: canAd,
        canGemRevive: canGems,
      );
      if (!mounted) {
        _dialogOpen = false;
        return;
      }

      if (action == LevelFailedAction.reviveWithAd) {
        final adRes = await AdService.instance.showRewardedAd(
          context,
          placement: AdPlacement.levelFailedRevive,
          bypassWhenRemoveAds: false,
        );
        if (!mounted) {
          _dialogOpen = false;
          return;
        }
        if (adRes != AdShowStatus.rewarded) {
          if (adRes == AdShowStatus.notReady) {
            AdService.showNotReadyToast(context, context.l10n.adNotReadyToast);
          }
          continue;
        }
        final ok = await ref
            .read(gameControllerProvider.notifier)
            .revive(viaAd: true);
        if (ok) {
          _dialogOpen = false;
          _resetIdleTimer();
          return;
        }
        continue;
      }

      if (action == LevelFailedAction.reviveWithGems) {
        final ok = await ref
            .read(gameControllerProvider.notifier)
            .revive(viaAd: false);
        if (ok) {
          _dialogOpen = false;
          _resetIdleTimer();
          return;
        }
        continue;
      }

      _dialogOpen = false;
      if (action == LevelFailedAction.retry) {
        await ref.read(gameControllerProvider.notifier).restartLevel();
        _resetIdleTimer();
        return;
      }
      context.go('/home');
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(
      gameControllerProvider.select((a) => a.asData?.value),
    );
    final colorblindMode = ref.watch(
      storageProvider.select((s) => s.colorblindMode),
    );
    final pendingAch = ref.watch(
      storageProvider.select((s) => s.pendingAchievementBanner),
    );
    final failStreak = ref.watch(
      storageProvider.select(
        (s) => s.failStreakFor(
          widget.levelNumber,
          mode: _effectiveMode,
          isDaily: widget.isDaily,
        ),
      ),
    );

    if (pendingAch != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tryShowPendingAchievementToast();
      });
    }

    ref.listen<AsyncValue<GameState>>(gameControllerProvider, (prev, next) {
      final prevData = prev?.asData?.value;
      final nextData = next.asData?.value;
      if (nextData == null) return;

      if (nextData.heartLossNonce != _lastHeartNonce) {
        _lastHeartNonce = nextData.heartLossNonce;
      }

      if (nextData.keyCollectNonce != _lastKeyCollectNonce) {
        _lastKeyCollectNonce = nextData.keyCollectNonce;
        final keyPt = nextData.lastCollectedKeyPoint;
        if (nextData.keyCollected && keyPt != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final size = MediaQuery.sizeOf(context);
            final src =
                _puzzleBoardKey.currentState?.globalPositionForGridPoint(
                  keyPt,
                ) ??
                Offset(size.width / 2, size.height * 0.45);
            unawaited(
              launchKeyFlyAnimation(
                context: context,
                sourceGlobalPosition: src,
                targetKey: _keyTargetKey,
              ),
            );
          });
        }
      }

      if (prevData?.status != GameStatus.won &&
          nextData.status == GameStatus.won) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onWon(nextData);
        });
      } else if (prevData?.status != GameStatus.failed &&
          nextData.status == GameStatus.failed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onFailed(nextData);
        });
      }
    });

    final progress = ref.watch(storageProvider);
    final extras = ref.watch(extrasProvider);
    final trailDef = CosmeticsCatalog.trailById(extras.equippedTrail);
    final boardDef = CosmeticsCatalog.boardById(extras.equippedBoard);
    final ItemDef? revealItem = switch (_effectiveMode) {
      GameMode.world => CategoryCatalog.itemForLevel(widget.levelNumber),
      GameMode.daily => CategoryCatalog.itemForDaily(widget.dailyDate),
      GameMode.event => EventCatalog.itemForLevelId(widget.levelNumber),
      GameMode.normal => null,
    };
    final shieldOn = gameState?.shieldActive ?? false;
    final defaultMax = GameController.startingLivesFor(
      levelNumber: widget.levelNumber,
      difficulty: progress.difficulty,
      isDaily: widget.isDaily,
    );
    final themeDef = ShopCatalog.themeById(progress.equippedTheme);
    final lives = gameState?.lives ?? defaultMax;
    final maxLives = gameState?.maxLives ?? defaultMax;
    final heartNonce = gameState?.heartLossNonce ?? 0;
    final reviveNonce = gameState?.reviveNonce ?? 0;

    final inTutorial =
        gameState != null &&
        gameState.tutorial &&
        gameState.status == GameStatus.playing &&
        !_tutorialSkipped;
    if (inTutorial && gameState.blockedNonce != _tutorialSeenBlockedNonce) {
      _tutorialSeenBlockedNonce = gameState.blockedNonce;
      _tutorialBlockedTipUntil = DateTime.now().add(
        const Duration(milliseconds: 2600),
      );
      Timer(const Duration(milliseconds: 2700), () {
        if (mounted) setState(() {});
      });
    }
    final showAdaptiveHelp =
        gameState != null &&
        gameState.status == GameStatus.playing &&
        failStreak >= 3 &&
        !gameState.adaptiveHelpShown &&
        !inTutorial;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleHomeOrBack();
      },
      child: AnimatedBuilder(
        animation: _screenShakeController,
        builder: (context, child) {
          final v = _screenShakeController.value;
          final dx = v > 0 && v < 1
              ? math.sin(v * math.pi * 6) * 5.0 * (1.0 - v)
              : 0.0;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: Stack(
          children: [
            ScreenScaffold(
              coinIconKey: _coinTargetKey,
              keyIconKey: _keyTargetKey,
              edgeToEdgeBody: true,
              leftButton: RoundIconButton(
                type: RoundIconButtonType.home,
                onPressed: _handleHomeOrBack,
              ),
              centerHeader: MediaQuery.withNoTextScaling(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lavenderSurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _levelInfo.primaryLabel,
                            style: AppTextStyles.lilita(
                              fontSize: 11.5,
                              color: AppColors.purpleDeep,
                              height: 1.05,
                            ),
                          ),
                          Text(
                            _levelInfo.secondaryLabel,
                            style: AppTextStyles.lilita(
                              fontSize: 9.0,
                              color: AppColors.purpleMuted,
                              height: 1.05,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GameHeartsRow(
                          lives: lives,
                          maxLives: maxLives,
                          lossNonce: heartNonce,
                          reviveNonce: reviveNonce,
                        ),
                        if (shieldOn) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.shield_rounded,
                            size: 18,
                            color: AppColors.cyanBannerBorder,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              body: gameState == null
                  ? (_showLoadingShimmer
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                      width: 148,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: AppColors.lavenderSurface,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                    )
                                    .animate(onPlay: (c) => c.repeat())
                                    .shimmer(
                                      duration: const Duration(
                                        milliseconds: 900,
                                      ),
                                    ),
                                const SizedBox(height: 10),
                                Text(
                                  'Generating board...',
                                  style: AppTextStyles.dialogBody.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink())
                  : Column(
                      children: [
                        Expanded(
                          child: Stack(
                            key: _boardStackKey,
                            fit: StackFit.expand,
                            children: [
                              Positioned.fill(
                                child: BoardBackground(def: boardDef),
                              ),
                              PuzzleBoard(
                                key: _puzzleBoardKey,
                                gameState: gameState,
                                revealItem: revealItem,
                                trail: trailDef,
                                theme: themeDef,
                                showDotGrid: progress.showDotGrid,
                                showHintHighlight: progress.showHintHighlight,
                                resetZoomOnNewLevel:
                                    progress.resetZoomOnNewLevel,
                                colorblindMode: colorblindMode,
                                onMotionSettled:
                                    _tryShowPendingAchievementToast,
                                onArrowAction: (piece, swipeDir) {
                                  _resetIdleTimer();
                                  final ctrl = ref.read(
                                    gameControllerProvider.notifier,
                                  );
                                  if (_removeMode) {
                                    setState(() => _removeMode = false);
                                    unawaited(ctrl.useRemoveBooster(piece));
                                    return;
                                  }
                                  ctrl.attemptMove(
                                    piece,
                                    swipeDirection: swipeDir,
                                  );
                                },
                              ),
                              if (showAdaptiveHelp)
                                Positioned(
                                  top: 6,
                                  left: 16,
                                  child: _AdaptiveHelpBanner(
                                    onTap: () {
                                      _resetIdleTimer();
                                      ref
                                          .read(gameControllerProvider.notifier)
                                          .useFreeAdHint(
                                            isAdaptiveAssist: true,
                                          );
                                    },
                                  ),
                                ),
                              if (_showIdleHintBanner &&
                                  !inTutorial &&
                                  gameState.status == GameStatus.playing)
                                Positioned(
                                  top: 6,
                                  right: 16,
                                  child: _WatchAdHintBanner(
                                    loading: _watchingAdHint,
                                    onTap: _watchAdForFreeHint,
                                  ),
                                ),
                              if (inTutorial) ..._buildTutorialCoach(gameState),
                              if (_removeMode)
                                Positioned(
                                  bottom: 8,
                                  left: 16,
                                  right: 16,
                                  child: _RemoveModeBanner(
                                    onCancel: () =>
                                        setState(() => _removeMode = false),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                GameHelperAction(
                                  type: RoundIconButtonType.hint,
                                  label: 'Hint',
                                  badgeText: progress.bonusHints > 0
                                      ? 'x${progress.bonusHints}'
                                      : '${GameController.hintCostCoins}',
                                  badgeShowsCoin: progress.bonusHints <= 0,
                                  onTap: _handleHint,
                                ),
                                GameHelperAction(
                                  type: RoundIconButtonType.removeArrow,
                                  label: 'Remove',
                                  badgeText:
                                      '${extras.boosterCount(BoosterKind.remove)}',
                                  badgeShowsCoin: false,
                                  active: _removeMode,
                                  onTap: () =>
                                      _useBooster(BoosterKind.remove, extras),
                                ),
                                GameHelperAction(
                                  type: RoundIconButtonType.shield,
                                  label: 'Shield',
                                  badgeText:
                                      '${extras.boosterCount(BoosterKind.shield)}',
                                  badgeShowsCoin: false,
                                  active: shieldOn,
                                  onTap: () =>
                                      _useBooster(BoosterKind.shield, extras),
                                ),
                                GameHelperAction(
                                  type: RoundIconButtonType.showPath,
                                  label: 'Path',
                                  badgeText:
                                      '${extras.boosterCount(BoosterKind.path)}',
                                  badgeShowsCoin: false,
                                  active: gameState.pathHintIds.isNotEmpty,
                                  onTap: () =>
                                      _useBooster(BoosterKind.path, extras),
                                ),
                              ],
                            ),
                          ),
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

class _AdaptiveHelpBanner extends StatelessWidget {
  const _AdaptiveHelpBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.limeMid, AppColors.limeBottom],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.white, width: 2.0),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowDrop,
              offset: Offset(0, 3),
              blurRadius: 5,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lightbulb_rounded,
              color: AppColors.white,
              size: 16,
            ),
            const SizedBox(width: 5),
            Text(
              'Need help? Free Hint',
              style: AppTextStyles.lilita(
                fontSize: 12.5,
                color: AppColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WatchAdHintBanner extends StatelessWidget {
  const _WatchAdHintBanner({required this.loading, required this.onTap});

  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = AppAnimations.reduceMotion(context);
    Widget pill = GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.pinkAdTop, AppColors.pinkAdBottom],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.white, width: 2.2),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowDrop,
              offset: Offset(0, 3),
              blurRadius: 5,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.white,
                ),
              )
            else
              const Icon(
                Icons.ondemand_video_rounded,
                color: AppColors.white,
                size: 18,
              ),
            const SizedBox(width: 6),
            Text(
              loading ? 'AD...' : 'FREE HINT',
              style: AppTextStyles.lilita(
                fontSize: 13,
                color: AppColors.white,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );

    if (!reduce && !loading) {
      pill = pill
          .animate()
          .slideX(
            begin: 0.35,
            end: 0,
            duration: const Duration(milliseconds: 280),
          )
          .fadeIn(duration: const Duration(milliseconds: 220))
          .then()
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
            begin: const Offset(1.0, 1.0),
            end: const Offset(1.05, 1.05),
            duration: const Duration(milliseconds: 900),
          );
    }
    return pill;
  }
}

class _RemoveModeBanner extends StatelessWidget {
  const _RemoveModeBanner({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.purpleDeep.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.auto_fix_high_rounded,
            color: AppColors.goldKeyTop,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tap any arrow to remove it',
              style: AppTextStyles.lilita(
                fontSize: 13.5,
                color: AppColors.white,
              ),
            ),
          ),
          GestureDetector(
            onTap: onCancel,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                'CANCEL',
                style: AppTextStyles.lilita(
                  fontSize: 12,
                  color: AppColors.pinkHintText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TutorialCoachBubble extends StatelessWidget {
  const _TutorialCoachBubble({
    super.key,
    required this.step,
    required this.text,
    required this.blocked,
    required this.onSkip,
  });

  final int step;
  final String text;
  final bool blocked;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: blocked ? AppColors.pinkHintBtn : AppColors.purpleBorder,
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22141B34),
            offset: Offset(0, 4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: blocked ? AppColors.pinkHintBtn : AppColors.purplePrimary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              blocked ? Icons.block_rounded : Icons.school_rounded,
              color: AppColors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'HOW TO PLAY  $step/3',
                          style: AppTextStyles.lilita(
                            fontSize: 11,
                            color: AppColors.purpleMuted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onSkip,
                      child: Text(
                        'SKIP',
                        style: AppTextStyles.lilita(
                          fontSize: 11.5,
                          color: AppColors.purplePrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: AppTextStyles.lilita(
                    fontSize: 13.5,
                    color: AppColors.purpleDeep,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
