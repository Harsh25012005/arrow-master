import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/legal_config.dart';
import '../../core/services/ad_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';
import 'backup_dialog.dart';
import '../../l10n/l10n_ext.dart';

/// Clean Settings dialog containing strictly working settings:
/// Music (toggle + volume), Sound effects (toggle + volume), Vibration,
/// Difficulty (Easy/Normal/Hard), Show dot grid, Show hint highlight,
/// Reduce motion (synced with Android), Reset zoom on new level,
/// Reset progress (with optional profile retention), and About
/// (version, Rate app, Privacy policy).
Future<void> showSettingsDialog(BuildContext context) {
  return showRibbonDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => const _SettingsDialog(),
  );
}

class _SettingsDialog extends ConsumerWidget {
  const _SettingsDialog();

  Future<void> _confirmResetProgress(
    BuildContext context,
    StorageNotifier storage,
    ExtrasNotifier extras,
  ) async {
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    final result = await showRibbonDialog<({bool resetProfile})>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => const _ConfirmResetDialog(),
    );

    if (result != null) {
      HapticService.instance.medium();
      AudioService.instance.playSfx('undo');
      await storage.resetProgress(resetProfile: result.resetProfile);
      await extras.resetProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Progress reset.',
                style: AppTextStyles.lilita(
                  fontSize: 15,
                  color: AppColors.white,
                ),
              ),
              backgroundColor: AppColors.purplePrimary,
              duration: const Duration(milliseconds: 1400),
            ),
          );
      }
    }
  }

  Future<void> _showRateAppDialog(BuildContext context) async {
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    final chosenStars = await showRibbonDialog<int>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const _RateAppDialog(),
    );
    if (chosenStars != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Thanks for your $chosenStars-star rating!',
              style: AppTextStyles.lilita(fontSize: 15, color: AppColors.white),
            ),
            backgroundColor: AppColors.purplePrimary,
            duration: const Duration(milliseconds: 1500),
          ),
        );
    }
  }

  Future<void> _showPrivacyPolicyDialog(BuildContext context) {
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    final l10n = context.l10n;
    return showRibbonDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RibbonDialog(
        title: l10n.privacyPolicyTitle,
        content: Text(
          l10n.privacyPolicyBody(LegalConfig.privacyPolicyUrl),
          textAlign: TextAlign.center,
          style: AppTextStyles.dialogBody.copyWith(fontSize: 15),
        ),
        actions: GameButton(
          label: l10n.dialogOkay,
          width: 180,
          height: 44,
          variant: GameButtonVariant.purple,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(storageProvider);
    final storage = ref.read(storageProvider.notifier);
    final systemReduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final l10n = context.l10n;
    final showPrivacyOptions = AdService.instance.isPrivacyOptionsAvailable;

    return RibbonDialog(
      title: l10n.settingsTitle,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AudioChannelControl(
                label: l10n.settingsMusic,
                enabled: progress.musicEnabled,
                volume: progress.musicVolume,
                onToggle: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setMusicEnabled(v);
                },
                onVolumeChanged: storage.previewMusicVolume,
                onVolumeEnd: storage.setMusicVolume,
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _AudioChannelControl(
                label: l10n.settingsSoundEffects,
                enabled: progress.sfxEnabled,
                volume: progress.sfxVolume,
                onToggle: (v) {
                  HapticService.instance.light();
                  storage.setSfxEnabled(v);
                  if (v) AudioService.instance.playSfx('button_tap');
                },
                onVolumeChanged: storage.previewSfxVolume,
                onVolumeEnd: (v) async {
                  await storage.setSfxVolume(v);
                  if (v > 0.01) {
                    AudioService.instance.playSfx('button_tap');
                  }
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsVibration,
                value: progress.hapticsEnabled,
                onChanged: (v) {
                  storage.setHapticsEnabled(v);
                  AudioService.instance.playSfx('button_tap');
                  if (v) HapticService.instance.light();
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _DifficultySelector(
                selected: progress.difficulty,
                onSelected: (d) {
                  HapticService.instance.selection();
                  AudioService.instance.playSfx('button_tap');
                  storage.setDifficulty(d);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsShowDotGrid,
                value: progress.showDotGrid,
                onChanged: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setShowDotGrid(v);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsShowHintHighlight,
                value: progress.showHintHighlight,
                onChanged: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setShowHintHighlight(v);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsColorblindMode,
                value: progress.colorblindMode,
                onChanged: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setColorblindMode(v);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsReduceMotion,
                subtitle: systemReduceMotion
                    ? 'Forced ON by Android accessibility setting'
                    : null,
                value: progress.reduceMotion || systemReduceMotion,
                onChanged: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setReduceMotion(v);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsResetZoom,
                value: progress.resetZoomOnNewLevel,
                onChanged: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setResetZoomOnNewLevel(v);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsReminders,
                value: progress.remindersEnabled,
                onChanged: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setRemindersEnabled(v);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 14),
              _ToggleRow(
                label: l10n.settingsAnalyticsOptIn,
                value: progress.analyticsOptIn,
                onChanged: (v) {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  storage.setAnalyticsOptIn(v);
                },
              ),
              const Divider(color: AppColors.subtleBorder, height: 16),
              Center(
                child: GestureDetector(
                  key: const ValueKey('settings_backup_button'),
                  onTap: () {
                    HapticService.instance.light();
                    AudioService.instance.playSfx('button_tap');
                    showBackupDialog(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lavenderSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.purpleBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.phonelink_setup_rounded,
                          size: 16,
                          color: AppColors.purplePrimary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Move to a new phone',
                              style: AppTextStyles.lilita(
                                fontSize: 14,
                                color: AppColors.purplePrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: GestureDetector(
                  onTap: () => _confirmResetProgress(
                    context,
                    storage,
                    ref.read(extrasProvider.notifier),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blockedRed.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l10n.settingsResetProgress,
                        style: AppTextStyles.lilita(
                          fontSize: 14,
                          color: AppColors.blockedRed,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Divider(color: AppColors.subtleBorder, height: 16),
              Column(
                children: [
                  Text(
                    l10n.settingsAbout,
                    style: AppTextStyles.lilita(
                      fontSize: 12,
                      color: AppColors.purpleMuted,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Arrow Master  •  v1.0.0 (1)',
                    style: AppTextStyles.dialogBody.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      GestureDetector(
                        onTap: () => _showRateAppDialog(context),
                        child: Text(
                          l10n.settingsRateApp,
                          style: AppTextStyles.textLink.copyWith(fontSize: 13),
                        ),
                      ),
                      Text(
                        '•',
                        style: AppTextStyles.dialogBody.copyWith(fontSize: 12),
                      ),
                      GestureDetector(
                        onTap: () => _showPrivacyPolicyDialog(context),
                        child: Text(
                          l10n.settingsPrivacyPolicy,
                          style: AppTextStyles.textLink.copyWith(fontSize: 13),
                        ),
                      ),
                      if (showPrivacyOptions) ...[
                        Text(
                          '•',
                          style: AppTextStyles.dialogBody.copyWith(
                            fontSize: 12,
                          ),
                        ),
                        GestureDetector(
                          onTap: () =>
                              AdService.instance.openPrivacyOptionsForm(),
                          child: Text(
                            l10n.settingsPrivacyOptions,
                            style: AppTextStyles.textLink.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: GameButton(
        label: l10n.settingsDone,
        width: 196,
        height: 44,
        variant: GameButtonVariant.green,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _ConfirmResetDialog extends StatefulWidget {
  const _ConfirmResetDialog();

  @override
  State<_ConfirmResetDialog> createState() => _ConfirmResetDialogState();
}

class _ConfirmResetDialogState extends State<_ConfirmResetDialog> {
  bool _alsoResetProfile = false;

  @override
  Widget build(BuildContext context) {
    return RibbonDialog(
      title: 'RESET PROGRESS?',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'This will erase all unlocked levels, coins, gems, keys, themes, and streaks.',
            textAlign: TextAlign.center,
            style: AppTextStyles.dialogBody,
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => _alsoResetProfile = !_alsoResetProfile),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.lavenderSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _alsoResetProfile
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    color: _alsoResetProfile
                        ? AppColors.purplePrimary
                        : AppColors.purpleMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Also reset name & avatar',
                      style: AppTextStyles.lilita(
                        fontSize: 13,
                        color: AppColors.purpleInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameButton(
            label: 'RESET ALL',
            width: 196,
            height: 44,
            variant: GameButtonVariant.pink,
            onPressed: () =>
                Navigator.of(context).pop((resetProfile: _alsoResetProfile)),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              HapticService.instance.light();
              AudioService.instance.playSfx('button_tap');
              Navigator.of(context).pop();
            },
            child: Text('Cancel', style: AppTextStyles.textLink),
          ),
        ],
      ),
    );
  }
}

class _RateAppDialog extends StatefulWidget {
  const _RateAppDialog();

  @override
  State<_RateAppDialog> createState() => _RateAppDialogState();
}

class _RateAppDialogState extends State<_RateAppDialog> {
  int _stars = 5;

  @override
  Widget build(BuildContext context) {
    return RibbonDialog(
      title: 'RATE ARROW MASTER',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Enjoying the puzzle challenges?',
            textAlign: TextAlign.center,
            style: AppTextStyles.dialogBody,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final active = i < _stars;
              return IconButton(
                iconSize: 30,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                constraints: const BoxConstraints(),
                onPressed: () {
                  HapticService.instance.selection();
                  AudioService.instance.playStarPop(i % 3);
                  setState(() => _stars = i + 1);
                },
                icon: Icon(
                  active ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: active ? AppColors.goldTileTop : AppColors.textMuted,
                ),
              );
            }),
          ),
        ],
      ),
      actions: GameButton(
        label: 'SUBMIT',
        width: 186,
        height: 44,
        variant: GameButtonVariant.green,
        onPressed: () => Navigator.of(context).pop(_stars),
      ),
    );
  }
}

class _AudioChannelControl extends StatelessWidget {
  const _AudioChannelControl({
    required this.label,
    required this.enabled,
    required this.volume,
    required this.onToggle,
    required this.onVolumeChanged,
    required this.onVolumeEnd,
  });

  final String label;
  final bool enabled;
  final double volume;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<double> onVolumeEnd;

  @override
  Widget build(BuildContext context) {
    final displayVol = enabled ? volume.clamp(0.0, 1.0) : 0.0;
    final pct = (displayVol * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToggleRow(
          label: '$label ($pct%)',
          value: enabled,
          onChanged: onToggle,
        ),
        SizedBox(
          height: 30,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: enabled
                  ? AppColors.purplePrimary
                  : AppColors.toggleOff,
              inactiveTrackColor: AppColors.lavenderSurface,
              thumbColor: AppColors.white,
              overlayColor: AppColors.purpleBorder.withValues(alpha: 0.25),
              trackHeight: 4.5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: displayVol,
              onChanged: onVolumeChanged,
              onChangeEnd: onVolumeEnd,
            ),
          ),
        ),
      ],
    );
  }
}

class _DifficultySelector extends StatelessWidget {
  const _DifficultySelector({required this.selected, required this.onSelected});

  final GameDifficulty selected;
  final ValueChanged<GameDifficulty> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                context.l10n.settingsDifficulty,
                style: AppTextStyles.lilita(
                  fontSize: 15,
                  color: AppColors.purpleInk,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${selected.startingHearts} hearts',
              style: AppTextStyles.lilita(
                fontSize: 12,
                color: AppColors.purpleMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.lavenderSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: GameDifficulty.values.map((d) {
              final active = d == selected;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onSelected(d),
                  child: AnimatedContainer(
                    duration: AppAnimations.orZero(
                      context,
                      const Duration(milliseconds: 160),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.purplePrimary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        switch (d) {
                          GameDifficulty.easy =>
                            context.l10n.settingsDifficultyEasy,
                          GameDifficulty.normal =>
                            context.l10n.settingsDifficultyNormal,
                          GameDifficulty.hard =>
                            context.l10n.settingsDifficultyHard,
                        },
                        textAlign: TextAlign.center,
                        style: AppTextStyles.lilita(
                          fontSize: 13,
                          color: active ? AppColors.white : AppColors.purpleInk,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final animDur = AppAnimations.orZero(
      context,
      const Duration(milliseconds: 180),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTextStyles.lilita(
                  fontSize: 15,
                  color: AppColors.purpleInk,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: AppTextStyles.dialogBody.copyWith(fontSize: 11),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: animDur,
            width: 50,
            height: 27,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? AppColors.limePrimary : AppColors.toggleOff,
              borderRadius: BorderRadius.circular(999),
            ),
            child: AnimatedAlign(
              duration: animDur,
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 21,
                height: 21,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadowDrop,
                      offset: Offset(0, 1),
                      blurRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
