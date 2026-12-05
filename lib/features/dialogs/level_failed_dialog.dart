import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/services/audio_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../../l10n/l10n_ext.dart';
import '../game/models/arrow_puzzle_models.dart';
import '../game/models/level_display_info.dart';

enum LevelFailedAction { reviveWithAd, reviveWithGems, retry, home }

/// Screen 4 — Level Failed dialog (`4 - Failed`): drops in with soft shake,
/// shaking/drooping stars + cracked heart artwork, descending fail tone,
/// REVIVE (+2 hearts via 20 Gems when affordable, or Rewarded Ad),
/// plus RETRY and HOME buttons.
Future<LevelFailedAction?> showLevelFailedDialog({
  required BuildContext context,
  required int levelNumber,
  GameMode mode = GameMode.world,
  bool isDaily = false,
  required int score,
  int playerGems = 0,
  int reviveGemCost = 20,
  bool canAdRevive = true,
  bool canGemRevive = true,
}) {
  return showRibbonDialog<LevelFailedAction>(
    context: context,
    elasticEnter: false,
    playShakeOnEnter: true,
    builder: (ctx) => _LevelFailedDialog(
      levelNumber: levelNumber,
      mode: mode,
      isDaily: isDaily,
      score: score,
      playerGems: playerGems,
      reviveGemCost: reviveGemCost,
      canAdRevive: canAdRevive,
      canGemRevive: canGemRevive,
    ),
  );
}

class _LevelFailedDialog extends StatefulWidget {
  const _LevelFailedDialog({
    required this.levelNumber,
    required this.mode,
    required this.isDaily,
    required this.score,
    required this.playerGems,
    required this.reviveGemCost,
    required this.canAdRevive,
    required this.canGemRevive,
  });

  final int levelNumber;
  final GameMode mode;
  final bool isDaily;
  final int score;
  final int playerGems;
  final int reviveGemCost;
  final bool canAdRevive;
  final bool canGemRevive;

  @override
  State<_LevelFailedDialog> createState() => _LevelFailedDialogState();
}

class _LevelFailedDialogState extends State<_LevelFailedDialog> {
  Timer? _sfxTimer;

  @override
  void initState() {
    super.initState();
    _sfxTimer = Timer(const Duration(milliseconds: 140), () {
      if (mounted) {
        AudioService.instance.playSfx('level_failed');
      }
    });
  }

  @override
  void dispose() {
    _sfxTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scoreStr = widget.score == 0 ? '00' : '${widget.score}';
    final hasEnoughGems = widget.playerGems >= widget.reviveGemCost;

    Widget artwork = Stack(
      alignment: Alignment.center,
      children: [
        const StarRowArtwork(gold: false),
        Positioned(
          bottom: 2,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
            ),
            child: const HeartIcon(size: 20, filled: true, cracking: true),
          ),
        ),
      ],
    );

    final fast = AppAnimations.reduceMotion(context);
    artwork = artwork
        .animate()
        .fadeIn(duration: Duration(milliseconds: fast ? 140 : 220))
        .shakeX(
          hz: fast ? 2 : 4,
          amount: fast ? 2.5 : 4,
          duration: Duration(milliseconds: fast ? 220 : 420),
        )
        .moveY(
          begin: -8,
          end: 0,
          duration: Duration(milliseconds: fast ? 180 : 360),
          curve: Curves.easeOutBack,
        );

    final levelInfo = LevelDisplayInfo.resolve(
      levelNumber: widget.levelNumber,
      mode: widget.mode,
      isDaily: widget.isDaily,
    );

    return RibbonDialog(
      title: 'FAILED !',
      levelLabel: levelInfo.primaryLabel,
      topArtwork: artwork,
      topArtworkOverlap: 18,
      cardBorderColor: AppColors.purpleBorder,
      cardEdgeColor: AppColors.dialogShadowEdge,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('SCORE', style: AppTextStyles.scoreLabel),
          const SizedBox(height: 4),
          Container(
            width: 152,
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.cyanScorePill,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              scoreStr,
              textAlign: TextAlign.center,
              style: AppTextStyles.scoreValue,
            ),
          ),
          if (widget.canAdRevive || widget.canGemRevive) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.lavenderSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const HeartIcon(size: 16, filled: true),
                  const SizedBox(width: 4),
                  Text(
                    '+2 REVIVE',
                    style: AppTextStyles.lilita(
                      fontSize: 13,
                      color: AppColors.purpleDeep,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const GemIcon(size: 16),
                  const SizedBox(width: 3),
                  Text(
                    '${widget.playerGems}',
                    style: AppTextStyles.lilita(
                      fontSize: 13,
                      color: AppColors.purpleMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.canAdRevive) ...[
            GameButton(
              label: context.l10n.dialogReviveAd,
              width: 196,
              height: 42,
              fontSize: 16,
              variant: GameButtonVariant.adPink,
              icon: const Icon(
                Icons.ondemand_video_rounded,
                color: AppColors.white,
                size: 18,
              ),
              trailingIcon: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HeartIcon(size: 15, filled: true),
                  SizedBox(width: 2),
                ],
              ),
              onPressed: () =>
                  Navigator.of(context).pop(LevelFailedAction.reviveWithAd),
            ),
            const SizedBox(height: 8),
          ],
          // Gems can't be bought, so only offer a gem revive the player can afford.
          if (widget.canGemRevive && hasEnoughGems) ...[
            GameButton(
              label: context.l10n.dialogReviveGems(widget.reviveGemCost),
              width: 196,
              height: 42,
              fontSize: 15,
              variant: GameButtonVariant.purple,
              icon: const GemIcon(size: 16),
              onPressed: () =>
                  Navigator.of(context).pop(LevelFailedAction.reviveWithGems),
            ),
            const SizedBox(height: 8),
          ],
          GameButton(
            label: context.l10n.dialogRetry,
            width: 196,
            height: 42,
            fontSize: 17,
            variant: GameButtonVariant.green,
            pulse: !(widget.canAdRevive || widget.canGemRevive),
            onPressed: () => Navigator.of(context).pop(LevelFailedAction.retry),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(LevelFailedAction.home),
            child: Text(context.l10n.navHome, style: AppTextStyles.textLink),
          ),
        ],
      ),
    );
  }
}
