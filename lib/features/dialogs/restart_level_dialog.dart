import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../../l10n/l10n_ext.dart';

/// Screen 11 — Restart Level dialog (`11 - Restart Level`).
Future<bool?> showRestartLevelDialog(
  BuildContext context, {
  String? levelLabel,
}) {
  return showRibbonDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _RestartLevelDialog(levelLabel: levelLabel),
  );
}

class _RestartLevelDialog extends StatelessWidget {
  const _RestartLevelDialog({this.levelLabel});

  final String? levelLabel;

  @override
  Widget build(BuildContext context) {
    return RibbonDialog(
      title: 'RESTART LEVEL?',
      levelLabel: levelLabel,
      content: Text(
        'Start the board over?\nYour moves on this attempt will reset.',
        textAlign: TextAlign.center,
        style: AppTextStyles.dialogBody,
      ),
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameButton(
            label: context.l10n.dialogRestart,
            width: 210,
            height: 46,
            variant: GameButtonVariant.pink,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () {
              HapticService.instance.light();
              AudioService.instance.playSfx('button_tap');
              Navigator.of(context).pop(false);
            },
            child: Text(
              context.l10n.dialogKeepPlaying,
              style: AppTextStyles.textLink,
            ),
          ),
        ],
      ),
    );
  }
}
