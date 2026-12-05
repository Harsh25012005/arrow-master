import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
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
import '../../core/widgets/ribbon_dialog.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../dialogs/settings_dialog.dart';
import '../game/data/world_catalog.dart';
import '../game/models/level_display_info.dart';
import '../shop/shop_catalog.dart';
import '../shop/shop_screen.dart';

String _formatThousands(int value) {
  final str = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final rem = str.length - i;
    buf.write(str[i]);
    if (rem > 1 && rem % 3 == 1) {
      buf.write(',');
    }
  }
  return value < 0 ? '-$buf' : '$buf';
}

/// Player Profile (`/profile`) styled cleanly after Daily Rewards & Prize
/// Machine: `ScreenScaffold` (yellow Back + CurrencyBar), cyan ticket banners,
/// 3D purple-bordered white cards, pink folded-tail ribbon nameplate,
/// `LevelTile`-styled lavender stat tiles, and Home-style 3D quick actions.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  void _onNavTap(NavTab tab) {
    switch (tab) {
      case NavTab.profile:
        break;
      case NavTab.home:
        context.go('/home');
      case NavTab.worlds:
        context.go('/worlds');
      case NavTab.shop:
        context.go('/shop');
    }
  }

  Future<void> _openEditNameDialog(String currentName) async {
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');

    final savedName = await showRibbonDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _EditNameDialog(initialName: currentName),
    );

    if (!mounted || savedName == null || savedName.isEmpty) return;
    await ref.read(storageProvider.notifier).updateProfile(name: savedName);
    AudioService.instance.playSfx('reward_claimed');
  }

  Future<void> _openAvatarPicker(
    int currentAvatarId,
    int currentBgIndex,
  ) async {
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    await showRibbonDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _AvatarPickerDialog(
        initialAvatarId: currentAvatarId,
        initialBgIndex: currentBgIndex,
        onSelected: (avatarId, bgIndex) {
          ref
              .read(storageProvider.notifier)
              .updateProfile(avatarId: avatarId, avatarBgIndex: bgIndex);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storageProvider);
    final streak = progress.effectiveStreak();
    final theme = ShopCatalog.themeById(progress.equippedTheme);
    final reduce = AppAnimations.reduceMotion(context);
    final clearedCount = progress.completedLevelCount;
    final nextWorldInfo = LevelDisplayInfo.fromCampaignLevel(
      progress.nextCampaignLevel,
    );
    final nextNormalInfo = LevelDisplayInfo.fromNormalLevel(
      progress.nextNormalLevel,
    );

    final statItems =
        <
          ({
            StatBadgeKind kind,
            Color accent,
            int value,
            String suffix,
            String label,
          })
        >[
          (
            kind: StatBadgeKind.flag,
            accent: AppColors.limePrimary,
            value: clearedCount,
            suffix: '',
            label: 'LEVELS CLEARED',
          ),
          (
            kind: StatBadgeKind.star,
            accent: AppColors.goldTileBottom,
            value: progress.totalStars,
            suffix: '',
            label: 'TOTAL STARS',
          ),
          (
            kind: StatBadgeKind.flame,
            accent: const Color(0xFFFF6B35),
            value: streak,
            suffix: streak == 1 ? ' DAY' : ' DAYS',
            label: 'DAILY STREAK',
          ),
          (
            kind: StatBadgeKind.coin,
            accent: AppColors.coinInner,
            value: progress.totalCoinsEarned,
            suffix: '',
            label: 'COINS EARNED',
          ),
          (
            kind: StatBadgeKind.key,
            accent: AppColors.goldKeyBottom,
            value: progress.totalKeysCollected,
            suffix: '',
            label: 'KEYS COLLECTED',
          ),
          (
            kind: StatBadgeKind.trophy,
            accent: AppColors.purplePrimary,
            value: progress.highestScore,
            suffix: '',
            label: 'BEST SCORE',
          ),
        ];

    return ScreenScaffold(
      backgroundColor: AppColors.background,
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
      bottomNavigationBar: BottomNavBar(
        activeTab: NavTab.profile,
        onTabSelected: _onNavTap,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 22),
        child: Column(
          children: [
            CyanTicketBanner(
              width: 210,
              height: 42,
              child: Text('PROFILE', style: AppTextStyles.bannerCyanDark),
            ),
            const SizedBox(height: 14),
            _ArcadePanelCard(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => _openAvatarPicker(
                      progress.avatarId,
                      progress.avatarBgIndex,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AvatarArtwork(
                          avatarId: progress.avatarId,
                          bgIndex: progress.avatarBgIndex,
                          size: AppSizes.px(context, 96),
                          borderWidth: 4,
                          borderColor: AppColors.purplePrimary,
                        ),
                        Positioned(
                          right: -2,
                          bottom: 0,
                          child: Container(
                            width: AppSizes.px(context, 30),
                            height: AppSizes.px(context, 30),
                            decoration: BoxDecoration(
                              color: AppColors.yellowBackTop,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.white,
                                width: 2.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.yellowBackShadow,
                                  offset: Offset(0, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.edit_rounded,
                              size: AppSizes.px(context, 16),
                              color: AppColors.purpleInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _openEditNameDialog(progress.playerName),
                    child: SizedBox(
                      width: 244,
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Positioned.fill(
                            child: CustomPaint(painter: PinkRibbonPainter()),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(44, 0, 44, 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    progress.playerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.ribbonTitle.copyWith(
                                      fontSize: 19,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.edit_rounded,
                                  size: 15,
                                  color: AppColors.white,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lavenderSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.purpleBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          'Player ID: #${progress.playerId}',
                          style: AppTextStyles.lilita(
                            fontSize: 12,
                            color: AppColors.purpleDeep,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cyanScorePill,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.cyanBannerBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          'CLASSIC: ${nextNormalInfo.primaryLabel}',
                          style: AppTextStyles.lilita(
                            fontSize: 12,
                            color: AppColors.inkNavy,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lavenderSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.purpleBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          'WORLDS: ${nextWorldInfo.primaryLabel}',
                          style: AppTextStyles.lilita(
                            fontSize: 12,
                            color: AppColors.purpleDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            CyanTicketBanner(
              width: 154,
              height: 34,
              child: Text(
                'STATS',
                style: AppTextStyles.bannerCyanDark.copyWith(fontSize: 17),
              ),
            ),
            const SizedBox(height: 10),
            _ArcadePanelCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _LevelsProgressStrip(
                    cleared: clearedCount,
                    total: WorldCatalog.totalLevels,
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: statItems.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.48,
                        ),
                    itemBuilder: (context, index) {
                      final item = statItems[index];
                      return _StatShowcaseTile(
                        kind: item.kind,
                        accent: item.accent,
                        value: item.value,
                        suffix: item.suffix,
                        label: item.label,
                        animateValues: !reduce,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            CyanTicketBanner(
              width: 196,
              height: 34,
              child: Text(
                'ARROW THEME',
                style: AppTextStyles.bannerCyanDark.copyWith(fontSize: 17),
              ),
            ),
            const SizedBox(height: 10),
            _ArcadePanelCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 72,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.purpleBorder,
                        width: 1.5,
                      ),
                    ),
                    child: CustomPaint(
                      painter: ThemeSnakePreviewPainter(theme: theme),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EQUIPPED ARROW THEME',
                          style: AppTextStyles.lilita(
                            fontSize: 10,
                            color: AppColors.purpleMuted,
                          ),
                        ),
                        Text(
                          theme.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.lilita(
                            fontSize: 17,
                            color: AppColors.purpleDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GameButton(
                    label: 'CHANGE',
                    width: 96,
                    height: 38,
                    fontSize: 13,
                    variant: GameButtonVariant.purple,
                    onPressed: () => context.go('/shop?tab=themes'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _QuickAction3DTile(
                  label: 'SETTINGS',
                  icon: Icons.settings_rounded,
                  topColor: AppColors.purpleMedium,
                  bottomColor: AppColors.purpleDeep,
                  onTap: () => showSettingsDialog(context),
                ),
                _QuickAction3DTile(
                  label: 'SHOP',
                  icon: Icons.shopping_bag_rounded,
                  topColor: AppColors.goldTileTop,
                  bottomColor: AppColors.goldTileBottom,
                  onTap: () => context.go('/shop'),
                ),
                _QuickAction3DTile(
                  label: 'WORLDS',
                  icon: Icons.public_rounded,
                  topColor: AppColors.limePrimary,
                  bottomColor: AppColors.limeBottom,
                  onTap: () => context.go('/worlds'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ArcadePanelCard extends StatelessWidget {
  const _ArcadePanelCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.purplePrimary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowDrop,
            offset: Offset(0, 4),
            blurRadius: 6,
          ),
        ],
      ),
      padding: const EdgeInsets.only(bottom: 4.5),
      child: Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.purplePrimary, width: 2.5),
        ),
        child: child,
      ),
    );
  }
}

class _LevelsProgressStrip extends StatelessWidget {
  const _LevelsProgressStrip({required this.cleared, required this.total});

  final int cleared;
  final int total;

  @override
  Widget build(BuildContext context) {
    final frac = (cleared / (total <= 0 ? 1 : total)).clamp(0.0, 1.0);
    final iconSz = AppSizes.statBadge(context) + 4;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.purpleBorder, width: 2.0),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: iconSz,
                height: iconSz,
                child: Center(child: LevelFlagArtwork(size: iconSz)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'LEVELS CLEARED  $cleared / $total',
                    style: AppTextStyles.lilita(
                      fontSize: 16,
                      color: AppColors.purpleDeep,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 9,
              backgroundColor: AppColors.white,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.limePrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatShowcaseTile extends StatelessWidget {
  const _StatShowcaseTile({
    required this.kind,
    required this.accent,
    required this.value,
    required this.suffix,
    required this.label,
    required this.animateValues,
  });

  final StatBadgeKind kind;
  final Color accent;
  final int value;
  final String suffix;
  final String label;
  final bool animateValues;

  Widget _buildRichStatArtwork(double size) {
    switch (kind) {
      case StatBadgeKind.flag:
        return LevelFlagArtwork(size: size);
      case StatBadgeKind.star:
        return StarArtwork(size: size, gold: true);
      case StatBadgeKind.flame:
        return StreakFlameArtwork(size: size);
      case StatBadgeKind.coin:
        return CoinIcon(size: size);
      case StatBadgeKind.key:
        return KeyIcon(size: size);
      case StatBadgeKind.trophy:
        return TrophyMedalArtwork(width: size, height: size);
    }
  }

  @override
  Widget build(BuildContext context) {
    final iconSz = AppSizes.statBadge(context) + 6;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.purpleBorder, width: 2.0),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: iconSz,
                height: iconSz,
                child: Center(child: _buildRichStatArtwork(iconSz)),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: animateValues
                      ? TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: value),
                          duration: const Duration(milliseconds: 520),
                          curve: Curves.easeOutCubic,
                          builder: (_, val, _) => Text(
                            '${_formatThousands(val)}$suffix',
                            style: AppTextStyles.lilita(
                              fontSize: 18,
                              color: AppColors.purpleDeep,
                            ),
                          ),
                        )
                      : Text(
                          '${_formatThousands(value)}$suffix',
                          style: AppTextStyles.lilita(
                            fontSize: 18,
                            color: AppColors.purpleDeep,
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyles.lilita(
                fontSize: 10,
                color: AppColors.purpleInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction3DTile extends StatelessWidget {
  const _QuickAction3DTile({
    required this.label,
    required this.icon,
    required this.topColor,
    required this.bottomColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color topColor;
  final Color bottomColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tileSz = AppSizes.homeTileSize(context);
    final iconSz = AppSizes.bottomNavIcon(context);
    return MediaQuery.withNoTextScaling(
      child: GestureDetector(
        onTap: () {
          HapticService.instance.light();
          AudioService.instance.playSfx('button_tap');
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: tileSz,
              height: tileSz,
              child: Container(
                decoration: BoxDecoration(
                  color: bottomColor,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadowDrop,
                      offset: Offset(0, 3),
                      blurRadius: 4,
                    ),
                  ],
                ),
                padding: const EdgeInsets.only(bottom: 4),
                child: Container(
                  decoration: BoxDecoration(
                    color: topColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: iconSz, color: AppColors.white),
                ),
              ),
            ),
            const SizedBox(height: 4),
            OutlinedArcadeText(
              label,
              style: AppTextStyles.lilita(
                fontSize: 11.5,
                color: AppColors.white,
                letterSpacing: 0.7,
              ),
              strokeColor: AppColors.purplePrizeStroke,
              strokeWidth: 2.8,
              shadowColor: AppColors.purplePrizeStroke,
              shadowOffset: const Offset(0, 1.2),
            ),
          ],
        ),
      ),
    );
  }
}

/// Self-contained StatefulWidget owning and safely disposing its
/// [TextEditingController] & [FocusNode] when its dialog transition closes.
class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final err = PlayerProgressState.validatePlayerName(_controller.text);
    if (err != null) {
      HapticService.instance.medium();
      AudioService.instance.playSfx('arrow_blocked');
      setState(() => _errorText = err);
      return;
    }
    final trimmed = _controller.text.trim();
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(trimmed);
  }

  void _cancel() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return RibbonDialog(
      title: 'EDIT NAME',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            focusNode: _focusNode,
            maxLength: 14,
            textAlign: TextAlign.center,
            style: AppTextStyles.lilita(
              fontSize: 18,
              color: AppColors.purpleDeep,
            ),
            decoration: InputDecoration(
              hintText: '2–14 characters',
              errorText: _errorText,
              counterText: '',
              filled: true,
              fillColor: AppColors.lavenderSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.purpleBorder,
                  width: 2,
                ),
              ),
            ),
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              }
            },
          ),
          const SizedBox(height: 6),
          Text(
            'Letters, numbers, spaces, and _ only',
            style: AppTextStyles.dialogBody.copyWith(fontSize: 11),
          ),
        ],
      ),
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameButton(
            label: 'SAVE',
            width: 184,
            height: 44,
            variant: GameButtonVariant.green,
            onPressed: _submit,
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _cancel,
            child: Text('Cancel', style: AppTextStyles.textLink),
          ),
        ],
      ),
    );
  }
}

class _AvatarPickerDialog extends StatefulWidget {
  const _AvatarPickerDialog({
    required this.initialAvatarId,
    required this.initialBgIndex,
    required this.onSelected,
  });

  final int initialAvatarId;
  final int initialBgIndex;
  final void Function(int avatarId, int bgIndex) onSelected;

  @override
  State<_AvatarPickerDialog> createState() => _AvatarPickerDialogState();
}

class _AvatarPickerDialogState extends State<_AvatarPickerDialog> {
  late int _avatarId;
  late int _bgIndex;

  @override
  void initState() {
    super.initState();
    _avatarId = widget.initialAvatarId;
    _bgIndex = widget.initialBgIndex;
  }

  void _commit(int avatarId, int bgIndex) {
    HapticService.instance.selection();
    AudioService.instance.playSfx('button_tap');
    setState(() {
      _avatarId = avatarId;
      _bgIndex = bgIndex;
    });
    widget.onSelected(_avatarId, _bgIndex);
  }

  @override
  Widget build(BuildContext context) {
    return RibbonDialog(
      title: 'CHOOSE AVATAR',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(kAvatarBgPalette.length, (i) {
              final sel = i == _bgIndex;
              return GestureDetector(
                onTap: () => _commit(_avatarId, i),
                child: AnimatedContainer(
                  duration: AppAnimations.simplified(
                    context,
                    const Duration(milliseconds: 160),
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: sel ? 30 : 24,
                  height: sel ? 30 : 24,
                  decoration: BoxDecoration(
                    color: kAvatarBgPalette[i],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: sel ? AppColors.purpleDeep : AppColors.white,
                      width: sel ? 3 : 2,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemBuilder: (context, index) {
                final sel = index == _avatarId;
                return GestureDetector(
                  onTap: () => _commit(index, _bgIndex),
                  child: AnimatedScale(
                    scale: sel ? 1.12 : 0.94,
                    duration: AppAnimations.simplified(
                      context,
                      const Duration(milliseconds: 220),
                      reduced: const Duration(milliseconds: 120),
                    ),
                    curve: Curves.easeOutBack,
                    child: AvatarArtwork(
                      avatarId: index,
                      bgIndex: _bgIndex,
                      size: 52,
                      borderWidth: sel ? 3.5 : 2,
                      borderColor: sel
                          ? AppColors.limePrimary
                          : AppColors.white,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      actions: GameButton(
        label: 'DONE',
        width: 184,
        height: 44,
        variant: GameButtonVariant.green,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
