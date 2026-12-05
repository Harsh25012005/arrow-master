import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/avatar_artwork.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../achievements/achievements_models.dart';
import '../dialogs/settings_dialog.dart';
import '../game/models/arrow_puzzle_models.dart';
import '../game/models/level_display_info.dart';
import '../../l10n/l10n_ext.dart';

/// Screen 2 — Home: circular arrow emblem, CHALLENGE (Daily Puzzle) + PRIZE
/// tiles on the left, DAILY rewards + ACHIEVEMENTS on the right, a tappable
/// "LEVEL XX" pill that opens the Classic level list, a CONTINUE button for
/// Classic levels, and the 4-tile bottom navigation bar.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.menuTheme);
    });
  }

  void _onNavTap(NavTab tab) {
    switch (tab) {
      case NavTab.home:
        break;
      case NavTab.worlds:
        context.go('/worlds');
      case NavTab.shop:
        context.go('/shop');
      case NavTab.profile:
        context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nextNormalLevel = ref.watch(
      storageProvider.select((s) => s.nextNormalLevel),
    );
    final keyCount = ref.watch(storageProvider.select((s) => s.keys));
    final canClaimDaily = ref.watch(
      storageProvider.select((s) => s.canClaimDailyToday),
    );
    final playerName = ref.watch(storageProvider.select((s) => s.playerName));
    final avatarId = ref.watch(storageProvider.select((s) => s.avatarId));
    final avatarBgIndex = ref.watch(
      storageProvider.select((s) => s.avatarBgIndex),
    );
    final prizeRound = ref.watch(storageProvider.select((s) => s.prizeRound));
    final savedBoard = ref.watch(storageProvider.select((s) => s.savedBoard));
    final achievementsHasClaimable = ref.watch(
      storageProvider.select((s) => s.hasAnyAchievementClaimable()),
    );
    final extras = ref.watch(extrasProvider);
    final freeSpin = extras.freeSpinAvailable;
    final dailyDoneToday = ref.watch(
      storageProvider.select((s) => s.dailyChallengeCompletedToday),
    );
    final prizeUnlocked =
        keyCount >= 3 || (prizeRound != null && prizeRound.picksRemaining > 0);
    // Home is the Classic hub: the pill and CONTINUE always point at Classic
    // levels. Shape levels resume from Worlds; the Daily Puzzle from its tile.
    final hasSavedClassic =
        savedBoard != null &&
        !savedBoard.isDaily &&
        savedBoard.resolvedMode == GameMode.normal;
    final activeLevelNum = hasSavedClassic
        ? savedBoard.levelNumber
        : nextNormalLevel;
    final displayInfo = LevelDisplayInfo.fromNormalLevel(activeLevelNum);
    final pillText = displayInfo.primaryLabel;
    final mainCtaLabel = hasSavedClassic
        ? context.l10n.homeResume
        : context.l10n.homeContinue;
    final reduce = AppAnimations.reduceMotion(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final emblemDiameter = (screenW * 0.43).clamp(124.0, 182.0);
    final tileSz = AppSizes.homeTileSize(context);
    final artW = AppSizes.homeTileArtworkWidth(context);
    final artH = AppSizes.homeTileArtworkHeight(context);

    Widget emblem = HomeArrowEmblem(circleDiameter: emblemDiameter);
    if (!reduce) {
      emblem = emblem
          .animate()
          .scale(
            begin: const Offset(0.94, 0.94),
            end: const Offset(1.0, 1.0),
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutBack,
          )
          .then()
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
            begin: const Offset(1.0, 1.0),
            end: const Offset(1.03, 1.03),
            duration: const Duration(milliseconds: 1900),
            curve: Curves.easeInOut,
          );
    }

    return ScreenScaffold(
      backgroundColor: AppColors.white,
      edgeToEdgeBody: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leftButton: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RoundIconButton(
            type: RoundIconButtonType.settings,
            onPressed: () => showSettingsDialog(context),
          ),
          const SizedBox(width: 8),
          MediaQuery.withNoTextScaling(
            child: GestureDetector(
              onTap: () {
                HapticService.instance.light();
                AudioService.instance.playSfx('button_tap');
                context.go('/profile');
              },
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: (screenW * 0.34).clamp(100.0, 128.0),
                ),
                padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
                decoration: BoxDecoration(
                  color: AppColors.lavenderSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.purpleBorder, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarArtwork(
                      avatarId: avatarId,
                      bgIndex: avatarBgIndex,
                      size: AppSizes.px(context, 28),
                      borderWidth: 1.5,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        playerName,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.lilita(
                          fontSize: 12.5,
                          color: AppColors.purpleDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        activeTab: NavTab.home,
        onTabSelected: _onNavTap,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxHeight < 500;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    Spacer(flex: isCompact ? 1 : 2),
                    emblem,
                    Spacer(flex: isCompact ? 1 : 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _HomeBadgeShortcut(
                              tileSize: tileSz,
                              label: 'CHALLENGE',
                              artwork: ChallengeTargetArtwork(
                                width: artW,
                                height: artH,
                              ),
                              badgeText: dailyDoneToday ? '✓' : '!',
                              badgeColor: dailyDoneToday
                                  ? AppColors.limeBottom
                                  : AppColors.pinkHintBtn,
                              wobble: !dailyDoneToday,
                              onTap: () => context.push('/challenge'),
                            ),
                            SizedBox(height: isCompact ? 6 : 8),
                            _HomeBadgeShortcut(
                              tileSize: tileSz,
                              label: 'SPIN',
                              artwork: SpinWheelArtwork(
                                width: artW,
                                height: artH,
                              ),
                              badgeText: freeSpin ? 'FREE' : null,
                              wobble: freeSpin,
                              onTap: () => context.push('/spin'),
                            ),
                            SizedBox(height: isCompact ? 6 : 8),
                            _HomeBadgeShortcut(
                              tileSize: tileSz,
                              label: context.l10n.homePrize,
                              artwork: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Opacity(
                                    opacity: prizeUnlocked ? 1.0 : 0.72,
                                    child: ChestArtwork(
                                      width: artW,
                                      height: artH,
                                    ),
                                  ),
                                  if (!prizeUnlocked)
                                    Positioned(
                                      right: -3,
                                      bottom: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(2.5),
                                        decoration: BoxDecoration(
                                          color: AppColors.purpleDeep,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.white,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.lock_rounded,
                                          size: 10,
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              badgeText: prizeUnlocked
                                  ? 'PRIZE READY'
                                  : '$keyCount/3',
                              badgeColor: prizeUnlocked
                                  ? AppColors.pinkHintBtn
                                  : AppColors.purpleDeep,
                              wobble: prizeUnlocked,
                              onTap: () {
                                if (prizeUnlocked) {
                                  context.push('/prize-machine');
                                } else {
                                  AudioService.instance.playSfx(
                                    'arrow_blocked',
                                  );
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const KeyIcon(size: 17),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                'Collect 3 keys to open the Prize Machine',
                                                style: AppTextStyles.lilita(
                                                  fontSize: 13.5,
                                                  color: AppColors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor:
                                            AppColors.purplePrimary,
                                        duration: const Duration(
                                          milliseconds: 1700,
                                        ),
                                      ),
                                    );
                                }
                              },
                            ),
                          ],
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _HomeBadgeShortcut(
                              tileSize: tileSz,
                              label: context.l10n.homeDaily,
                              artwork: DailyCalendarArtwork(
                                width: artW,
                                height: artH,
                              ),
                              badgeText: canClaimDaily ? '!' : null,
                              onTap: () => context.push('/daily-rewards'),
                            ),
                            SizedBox(height: isCompact ? 6 : 8),
                            _HomeBadgeShortcut(
                              tileSize: tileSz,
                              label: 'RUSH',
                              artwork: StopwatchArtwork(
                                width: artW,
                                height: artH,
                              ),
                              badgeText: null,
                              onTap: () => context.push('/rush'),
                            ),
                            SizedBox(height: isCompact ? 6 : 8),
                            _HomeBadgeShortcut(
                              tileSize: tileSz,
                              label: kAchievementsDisplayName,
                              artwork: TrophyMedalArtwork(
                                width: artW,
                                height: artH,
                              ),
                              badgeText: achievementsHasClaimable ? '!' : null,
                              wobble: achievementsHasClaimable,
                              onTap: () => context.push('/achievements'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: isCompact ? 6 : 10),
                    MediaQuery.withNoTextScaling(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              HapticService.instance.light();
                              AudioService.instance.playSfx('button_tap');
                              context.push('/levels');
                            },
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(20, 6, 14, 6),
                              decoration: BoxDecoration(
                                color: AppColors.lavenderSurface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.purpleBorder,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    pillText,
                                    style: AppTextStyles.levelPill,
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.grid_view_rounded,
                                    size: 16,
                                    color: AppColors.purplePrimary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isCompact ? 10 : 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GameButton(
                        label: mainCtaLabel,
                        width: double.infinity,
                        height: 48,
                        fontSize: 21,
                        variant: GameButtonVariant.green,
                        pulse: true,
                        shimmer: true,
                        onPressed: () =>
                            context.push('/game/normal/$activeLevelNum'),
                      ),
                    ),
                    SizedBox(height: isCompact ? 12 : 18),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeBadgeShortcut extends StatelessWidget {
  const _HomeBadgeShortcut({
    required this.tileSize,
    required this.label,
    required this.artwork,
    required this.badgeText,
    required this.onTap,
    this.badgeColor = AppColors.pinkHintBtn,
    this.wobble = false,
  });

  final double tileSize;
  final String label;
  final Widget artwork;
  final String? badgeText;
  final Color badgeColor;
  final VoidCallback onTap;
  final bool wobble;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppAnimations.reduceMotion(context);
    Widget iconWidget = SizedBox(
      width: tileSize,
      height: tileSize,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.purpleDeep,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              offset: Offset(0, 3),
              blurRadius: 4,
            ),
          ],
        ),
        padding: const EdgeInsets.only(bottom: 3.5),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFAF6FF), AppColors.lavenderSurface],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.purpleBorder, width: 2.0),
          ),
          alignment: Alignment.center,
          child: artwork,
        ),
      ),
    );

    if (wobble && !reduceMotion) {
      iconWidget = iconWidget
          .animate(onPlay: (c) => c.repeat())
          .shake(
            hz: 3.2,
            rotation: 0.06,
            duration: const Duration(milliseconds: 560),
          )
          .then(delay: const Duration(milliseconds: 1600));
    }

    return MediaQuery.withNoTextScaling(
      child: GestureDetector(
        onTap: () {
          HapticService.instance.light();
          AudioService.instance.playSfx('button_tap');
          onTap();
        },
        child: SizedBox(
          width: tileSize + 34,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  iconWidget,
                  if (badgeText != null)
                    Positioned(
                      top: -6,
                      right: badgeText!.length > 3 ? -20 : -8,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: badgeText!.length > 3 ? 6 : 5.5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.white,
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              offset: Offset(0, 2),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                        child: Text(
                          badgeText!,
                          style: AppTextStyles.lilita(
                            fontSize: badgeText!.length > 3 ? 8.5 : 10,
                            color: AppColors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: OutlinedArcadeText(
                  label,
                  style: AppTextStyles.lilita(
                    fontSize: 13.5,
                    color: AppColors.white,
                    letterSpacing: 1.1,
                  ),
                  strokeColor: AppColors.purplePrizeStroke,
                  strokeWidth: 3.0,
                  shadowColor: AppColors.purplePrizeStroke,
                  shadowOffset: const Offset(0, 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
