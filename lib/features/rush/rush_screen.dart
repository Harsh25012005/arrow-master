import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../dialogs/simple_reward_dialog.dart';
import '../game/data/level_repository.dart';
import '../game/models/arrow_puzzle_models.dart';
import '../game/widgets/puzzle_board.dart';
import '../shop/cosmetics_catalog.dart';
import '../shop/shop_catalog.dart';

enum _RushPhase { intro, playing, over }

/// Timed Rush: clear as many small Classic boards as possible in 60 seconds.
/// Wrong taps cost 3 seconds instead of hearts. Best score is saved and
/// every cleared board pays coins.
class RushScreen extends ConsumerStatefulWidget {
  const RushScreen({super.key});

  static const Duration roundLength = Duration(seconds: 60);
  static const Duration wrongTapPenalty = Duration(seconds: 3);
  static const int coinsPerBoard = 10;

  /// Classic level used for the [index]-th board of a run (small, growing).
  static int levelForBoard(int index, math.Random rnd) =>
      (4 + index * 3 + rnd.nextInt(3)).clamp(4, 60);

  @override
  ConsumerState<RushScreen> createState() => _RushScreenState();
}

class _RushScreenState extends ConsumerState<RushScreen> {
  final math.Random _rnd = math.Random();
  _RushPhase _phase = _RushPhase.intro;
  GameState? _board;
  Future<ArrowLevel>? _nextBoard;
  int _boardIndex = 0;
  int _score = 0;
  int _msLeft = RushScreen.roundLength.inMilliseconds;
  Timer? _timer;
  DateTime _lastTick = DateTime.now();
  bool _penaltyFlash = false;
  bool _newBest = false;
  bool _loading = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<ArrowLevel> _loadBoard(int index) => LevelRepository.instance
      .loadLevel(RushScreen.levelForBoard(index, _rnd), mode: GameMode.normal);

  GameState _stateFor(ArrowLevel raw) {
    final level = raw.withoutKey();
    return GameState(
      level: level,
      remainingArrows: level.arrows,
      moveHistory: const <GameMoveRecord>[],
      lives: 99,
      maxLives: 99,
      score: 0,
      status: GameStatus.playing,
      isDailyChallenge: false,
      mode: GameMode.normal,
      keyCollected: true,
    );
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _score = 0;
      _boardIndex = 0;
      _msLeft = RushScreen.roundLength.inMilliseconds;
      _newBest = false;
    });
    final first = await _loadBoard(0);
    if (!mounted) return;
    _nextBoard = _loadBoard(1);
    setState(() {
      _board = _stateFor(first);
      _phase = _RushPhase.playing;
      _loading = false;
    });
    AudioService.instance.enterGameplay();
    _lastTick = DateTime.now();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  }

  void _tick() {
    if (!mounted || _phase != _RushPhase.playing) return;
    final now = DateTime.now();
    final dt = now.difference(_lastTick).inMilliseconds;
    _lastTick = now;
    setState(() => _msLeft = math.max(0, _msLeft - dt));
    if (_msLeft <= 0) unawaited(_finish());
  }

  Future<void> _onTap(ArrowPiece piece) async {
    final board = _board;
    if (board == null || _phase != _RushPhase.playing) return;
    if (!board.remainingArrows.any((a) => a.id == piece.id)) return;

    if (board.isArrowFree(piece)) {
      HapticService.instance.light();
      AudioService.instance.playArrowMove(piece.direction.wireName);
      final remaining = board.remainingArrows
          .where((a) => a.id != piece.id)
          .toList(growable: false);
      setState(() => _board = board.copyWith(remainingArrows: remaining));
      if (remaining.isEmpty) {
        _score++;
        AudioService.instance.playSfx('star_pop');
        _boardIndex++;
        final pending = _nextBoard ?? _loadBoard(_boardIndex);
        _nextBoard = _loadBoard(_boardIndex + 1);
        final next = await pending;
        if (!mounted || _phase != _RushPhase.playing) return;
        setState(() => _board = _stateFor(next));
      }
      return;
    }

    HapticService.instance.medium();
    AudioService.instance.playSfx('arrow_blocked');
    setState(() {
      _msLeft = math.max(
        0,
        _msLeft - RushScreen.wrongTapPenalty.inMilliseconds,
      );
      _board = board.copyWith(
        blockedArrowId: piece.id,
        blockedNonce: board.blockedNonce + 1,
      );
      _penaltyFlash = true;
    });
    Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _penaltyFlash = false);
    });
  }

  Future<void> _finish() async {
    if (_phase != _RushPhase.playing) return;
    _timer?.cancel();
    setState(() => _phase = _RushPhase.over);
    AudioService.instance.exitGameplay();
    final coins = _score * RushScreen.coinsPerBoard;
    final best = await ref
        .read(extrasProvider.notifier)
        .submitRushScore(_score);
    if (coins > 0) await ref.read(storageProvider.notifier).addCoins(coins);
    if (!mounted) return;
    setState(() => _newBest = best);
    await showSimpleRewardDialog(
      context: context,
      title: best ? 'NEW BEST!' : "TIME'S UP!",
      subLabel: 'RUSH MODE',
      artwork: const StopwatchArtwork(width: 70, height: 56),
      message:
          'Boards cleared: $_score\nBest: ${ref.read(extrasProvider).rushBest}'
          '${coins > 0 ? '\n+$coins coins' : ''}',
      buttonLabel: 'OK',
      sound: best ? 'level_complete' : 'reward_claimed',
    );
  }

  @override
  Widget build(BuildContext context) {
    final extras = ref.watch(extrasProvider);
    final progress = ref.watch(storageProvider);
    return ScreenScaffold(
      edgeToEdgeBody: true,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () {
          _timer?.cancel();
          if (_phase == _RushPhase.playing) {
            AudioService.instance.exitGameplay();
          }
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      body: switch (_phase) {
        _RushPhase.playing => _buildPlaying(extras, progress),
        _ => _buildIntro(extras),
      },
    );
  }

  Widget _buildIntro(ExtrasState extras) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        children: [
          CyanTicketBanner(
            width: 190,
            height: 40,
            child: OutlinedArcadeText(
              'RUSH',
              style: AppTextStyles.bannerCyanLight,
              strokeColor: AppColors.cyanBannerBorder,
              strokeWidth: 3.0,
              shadowColor: AppColors.cyanBannerBorder,
              shadowOffset: const Offset(0, 1.5),
            ),
          ),
          const SizedBox(height: 24),
          const StopwatchArtwork(width: 120, height: 96),
          const SizedBox(height: 16),
          Text(
            '60 SECONDS',
            style: AppTextStyles.lilita(
              fontSize: 26,
              color: AppColors.purpleDeep,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Clear as many small boards as you can.\n'
            'Wrong tap = -3 seconds. +${RushScreen.coinsPerBoard} coins per board.',
            textAlign: TextAlign.center,
            style: AppTextStyles.dialogBody,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.lavenderSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.purpleBorder, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.goldKeyBottom,
                ),
                const SizedBox(width: 6),
                Text(
                  'BEST: ${extras.rushBest}',
                  style: AppTextStyles.lilita(
                    fontSize: 17,
                    color: AppColors.purpleDeep,
                  ),
                ),
              ],
            ),
          ),
          if (_phase == _RushPhase.over) ...[
            const SizedBox(height: 10),
            Text(
              _newBest
                  ? 'New best: $_score boards!'
                  : 'Last run: $_score boards',
              style: AppTextStyles.lilita(
                fontSize: 15,
                color: AppColors.pinkHintBtn,
              ),
            ),
          ],
          const SizedBox(height: 24),
          GameButton(
            label: _loading
                ? 'LOADING...'
                : (_phase == _RushPhase.over ? 'PLAY AGAIN' : 'START'),
            width: 220,
            height: 52,
            fontSize: 21,
            variant: GameButtonVariant.green,
            pulse: !_loading,
            enabled: !_loading,
            onPressed: _start,
          ),
        ],
      ),
    );
  }

  Widget _buildPlaying(ExtrasState extras, PlayerProgressState progress) {
    final board = _board!;
    final secs = (_msLeft / 1000).ceil();
    final frac = _msLeft / RushScreen.roundLength.inMilliseconds;
    final low = secs <= 10;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _penaltyFlash
                      ? AppColors.pinkHintBtn
                      : (low
                            ? AppColors.pinkRibbonTop
                            : AppColors.purplePrimary),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.timer_rounded,
                      size: 18,
                      color: AppColors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _penaltyFlash ? '-3s' : '${secs}s',
                      style: AppTextStyles.lilita(
                        fontSize: 16,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: frac.clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: AppColors.lavenderSurface,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      low ? AppColors.pinkHintBtn : AppColors.limePrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'x$_score',
                style: AppTextStyles.lilita(
                  fontSize: 20,
                  color: AppColors.purpleDeep,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PuzzleBoard(
            key: ValueKey('rush_board_$_boardIndex'),
            gameState: board,
            theme: ShopCatalog.themeById(progress.equippedTheme),
            trail: CosmeticsCatalog.trailById(extras.equippedTrail),
            showDotGrid: progress.showDotGrid,
            showHintHighlight: false,
            colorblindMode: progress.colorblindMode,
            onArrowAction: (piece, _) => _onTap(piece),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
