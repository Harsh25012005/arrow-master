import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/level_tile.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../game/data/world_catalog.dart';
import '../game/models/arrow_puzzle_models.dart';

/// Classic (Normal) square-grid level list, opened from the Home "LEVEL XX"
/// pill. Shows every Classic level with stars, lock state and a RESUME tag,
/// and scrolls straight to the player's current level.
class ClassicLevelsScreen extends ConsumerStatefulWidget {
  const ClassicLevelsScreen({super.key});

  @override
  ConsumerState<ClassicLevelsScreen> createState() =>
      _ClassicLevelsScreenState();
}

class _ClassicLevelsScreenState extends ConsumerState<ClassicLevelsScreen> {
  static const int _columns = 4;
  static const double _spacing = 10.0;
  static const double _tileAspect = 0.90;
  static const double _gridSidePadding = 16.0;

  final ScrollController _scroll = ScrollController();
  bool _didInitialScroll = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.menuTheme);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToLevel(int level, double gridWidth, double viewportHeight) {
    if (_didInitialScroll || !_scroll.hasClients) return;
    _didInitialScroll = true;
    final tileW =
        (gridWidth - _gridSidePadding * 2 - _spacing * (_columns - 1)) /
        _columns;
    final rowH = tileW / _tileAspect + _spacing;
    final row = (level - 1) ~/ _columns;
    final target = (row * rowH - viewportHeight * 0.35).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.jumpTo(target);
  }

  void _openLevel(int level) {
    context.push('/game/normal/$level');
  }

  void _showLocked(int level) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Clear LEVEL ${(level - 1).toString().padLeft(2, '0')} to unlock LEVEL ${level.toString().padLeft(2, '0')}!',
            style: AppTextStyles.lilita(fontSize: 13.5, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1300),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storageProvider);
    const total = CategoryCatalog.totalLevels;
    final unlockedUpTo = progress.normalUnlockedLevel.clamp(1, total);
    final saved = progress.savedBoard;
    final todayKey = PlayerProgressState.dateKey();
    final savedValid =
        saved != null && (!saved.isDaily || saved.dailyDateKey == todayKey);
    final resumeLevel =
        savedValid && !saved.isDaily && saved.resolvedMode == GameMode.normal
        ? saved.levelNumber
        : null;
    final currentLevel = resumeLevel ?? progress.nextNormalLevel;
    final cleared = progress.normalCompletedCount;
    var stars = 0;
    for (var lv = 1; lv <= total; lv++) {
      stars += progress.starsForLevel(lv, mode: GameMode.normal);
    }

    return ScreenScaffold(
      edgeToEdgeBody: true,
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
      body: Column(
        children: [
          const SizedBox(height: 4),
          CyanTicketBanner(
            width: 190,
            height: 40,
            child: OutlinedArcadeText(
              'LEVELS',
              style: AppTextStyles.bannerCyanLight,
              strokeColor: AppColors.cyanBannerBorder,
              strokeWidth: 3.0,
              shadowColor: AppColors.cyanBannerBorder,
              shadowOffset: const Offset(0, 1.5),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _gridSidePadding),
            child: _ClassicSummaryCard(
              currentLevel: currentLevel,
              isResume: resumeLevel != null,
              cleared: cleared,
              total: total,
              stars: stars,
              onPlay: () => _openLevel(currentLevel),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _scrollToLevel(
                    currentLevel,
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                });
                return GridView.builder(
                  key: const ValueKey('classic_levels_grid'),
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    _gridSidePadding,
                    4,
                    _gridSidePadding,
                    24,
                  ),
                  itemCount: total,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _columns,
                    mainAxisSpacing: _spacing,
                    crossAxisSpacing: _spacing,
                    childAspectRatio: _tileAspect,
                  ),
                  itemBuilder: (context, index) {
                    final lv = index + 1;
                    final starsEarned = progress.starsForLevel(
                      lv,
                      mode: GameMode.normal,
                    );
                    final unlocked = lv <= unlockedUpTo;
                    final tileState = starsEarned > 0
                        ? LevelTileState.completed
                        : (unlocked
                              ? LevelTileState.current
                              : LevelTileState.locked);
                    return LevelTile(
                      key: ValueKey('classic_level_$lv'),
                      levelNumber: lv,
                      state: tileState,
                      stars: starsEarned,
                      isResume: resumeLevel == lv,
                      onTap: () => unlocked ? _openLevel(lv) : _showLocked(lv),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassicSummaryCard extends StatelessWidget {
  const _ClassicSummaryCard({
    required this.currentLevel,
    required this.isResume,
    required this.cleared,
    required this.total,
    required this.stars,
    required this.onPlay,
  });

  final int currentLevel;
  final bool isResume;
  final int cleared;
  final int total;
  final int stars;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : (cleared / total).clamp(0.0, 1.0);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.purpleDeep,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.purpleOkTop, AppColors.purplePrimary],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.purpleBorder, width: 2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CLASSIC GRID',
                    style: AppTextStyles.lilita(
                      fontSize: 11,
                      color: AppColors.white.withValues(alpha: 0.88),
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    'LEVEL ${currentLevel.toString().padLeft(2, '0')}',
                    style: AppTextStyles.lilita(
                      fontSize: 24,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 7,
                      backgroundColor: AppColors.white.withValues(alpha: 0.25),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.limePrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$cleared / $total cleared',
                          style: AppTextStyles.lilita(
                            fontSize: 11.5,
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: AppColors.goldKeyTop,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '$stars',
                          style: AppTextStyles.lilita(
                            fontSize: 11.5,
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            GameButton(
              label: isResume ? 'RESUME' : 'PLAY',
              width: 104,
              height: 42,
              fontSize: 17,
              variant: GameButtonVariant.green,
              pulse: true,
              onPressed: onPlay,
            ),
          ],
        ),
      ),
    );
  }
}
