import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../../l10n/l10n_ext.dart';

enum PausedAction { resume, restart, leave }

/// Screen 10 — Paused dialog (`10 - Paused`).
Future<PausedAction?> showPausedDialog(
  BuildContext context, {
  String? levelLabel,
}) {
  return showRibbonDialog<PausedAction>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _PausedDialog(levelLabel: levelLabel),
  );
}

class _PausedDialog extends StatelessWidget {
  const _PausedDialog({this.levelLabel});

  final String? levelLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return RibbonDialog(
      title: l10n.dialogPaused,
      levelLabel: levelLabel,
      content: Text(
        'Your puzzle is saved.\nPick up where you left off.',
        textAlign: TextAlign.center,
        style: AppTextStyles.dialogBody,
      ),
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameButton(
            label: l10n.dialogResume,
            width: 210,
            height: 46,
            variant: GameButtonVariant.green,
            onPressed: () => Navigator.of(context).pop(PausedAction.resume),
          ),
          const SizedBox(height: 12),
          GameButton(
            label: l10n.dialogRestart,
            width: 210,
            height: 42,
            fontSize: 18,
            variant: GameButtonVariant.purple,
            onPressed: () => Navigator.of(context).pop(PausedAction.restart),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () {
              HapticService.instance.light();
              AudioService.instance.playSfx('button_tap');
              Navigator.of(context).pop(PausedAction.leave);
            },
            child: Text(l10n.dialogLeaveGame, style: AppTextStyles.textLink),
          ),
        ],
      ),
    );
  }
}
