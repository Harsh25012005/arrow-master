import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../../l10n/l10n_ext.dart';

/// Screen 12 — Leave Game dialog (`12 - Leave Game`).
Future<bool?> showLeaveGameDialog(BuildContext context, {String? levelLabel}) {
  return showRibbonDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _LeaveGameDialog(levelLabel: levelLabel),
  );
}

class _LeaveGameDialog extends StatelessWidget {
  const _LeaveGameDialog({this.levelLabel});

  final String? levelLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return RibbonDialog(
      title: l10n.dialogLeaveGame,
      levelLabel: levelLabel,
      content: Text(
        'Return home now?\nYou can continue\nthis puzzle later.',
        textAlign: TextAlign.center,
        style: AppTextStyles.dialogBody,
      ),
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameButton(
            label: l10n.dialogQuit,
            width: 210,
            height: 46,
            variant: GameButtonVariant.purple,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () {
              HapticService.instance.light();
              AudioService.instance.playSfx('button_tap');
              Navigator.of(context).pop(false);
            },
            child: Text(l10n.dialogKeepPlaying, style: AppTextStyles.textLink),
          ),
        ],
      ),
    );
  }
}
