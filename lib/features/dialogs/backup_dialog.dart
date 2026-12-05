import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';

/// "Move to a new phone": copy a backup code here, paste it on the new phone.
Future<void> showBackupDialog(BuildContext context) {
  return showRibbonDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => const _BackupDialog(),
  );
}

class _BackupDialog extends ConsumerStatefulWidget {
  const _BackupDialog();

  @override
  ConsumerState<_BackupDialog> createState() => _BackupDialogState();
}

class _BackupDialogState extends ConsumerState<_BackupDialog> {
  final TextEditingController _code = TextEditingController();
  String? _status;
  bool _statusIsError = false;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _setStatus(String text, {bool error = false}) {
    setState(() {
      _status = text;
      _statusIsError = error;
    });
  }

  Future<void> _copy() async {
    final prefs = ref.read(sharedPreferencesProvider);
    // Make sure any pending slider/settings writes are saved first.
    await ref.read(storageProvider.notifier).flushPending();
    final code = BackupService.export(prefs);
    await Clipboard.setData(ClipboardData(text: code));
    HapticService.instance.light();
    AudioService.instance.playSfx('reward_claimed');
    _setStatus(
      'Backup code copied! Save it somewhere safe, for example send it '
      'to yourself by email or chat.',
    );
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      _code.text = text;
      setState(() {});
    }
  }

  static String _errorText(RestoreResult r) => switch (r) {
    RestoreResult.invalidCode =>
      "That isn't an Arrow Master backup code. It should start with AMB1.",
    RestoreResult.damagedCode =>
      'This code is incomplete or damaged. Copy the whole code again.',
    RestoreResult.wrongVersion =>
      'This code is from a different version of the game.',
    RestoreResult.ok => '',
  };

  Future<void> _restore() async {
    final raw = _code.text;
    final check = BackupService.validate(raw);
    if (check != RestoreResult.ok) {
      AudioService.instance.playSfx('arrow_blocked');
      _setStatus(_errorText(check), error: true);
      return;
    }
    final confirmed = await showRibbonDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RibbonDialog(
        title: 'RESTORE?',
        content: Text(
          'This replaces ALL progress on this phone with the backup. '
          "This can't be undone.",
          textAlign: TextAlign.center,
          style: AppTextStyles.dialogBody,
        ),
        actions: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameButton(
              label: 'RESTORE',
              width: 180,
              height: 44,
              variant: GameButtonVariant.green,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => Navigator.of(ctx).pop(false),
              child: Text('Cancel', style: AppTextStyles.textLink),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final prefs = ref.read(sharedPreferencesProvider);
    final result = await BackupService.restore(prefs, raw);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result != RestoreResult.ok) {
      _setStatus(_errorText(result), error: true);
      return;
    }
    // Reload everything from the restored save.
    ref.invalidate(storageProvider);
    ref.invalidate(extrasProvider);
    final restored = ref.read(storageProvider);
    HapticService.instance.enabled = restored.hapticsEnabled;
    AudioService.instance.toggleSfx(restored.sfxEnabled);
    await AudioService.instance.setSfxVolume(restored.sfxVolume);
    await AudioService.instance.setMusicVolume(restored.musicVolume);
    await AudioService.instance.toggleMusic(restored.musicEnabled);
    if (!mounted) return;
    HapticService.instance.medium();
    AudioService.instance.playSfx('level_complete');
    final messenger = ScaffoldMessenger.maybeOf(context);
    final router = GoRouter.maybeOf(context);
    Navigator.of(context).popUntil((r) => r is! PopupRoute);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Progress restored!',
            style: AppTextStyles.lilita(fontSize: 15, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1800),
        ),
      );
    router?.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return RibbonDialog(
      title: 'NEW PHONE',
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 380),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '1. On your OLD phone: copy your backup code.',
                style: AppTextStyles.dialogBody.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 8),
              Center(
                child: GameButton(
                  label: 'COPY BACKUP CODE',
                  width: 220,
                  height: 42,
                  fontSize: 15,
                  variant: GameButtonVariant.green,
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: AppColors.white,
                    size: 18,
                  ),
                  onPressed: _copy,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '2. On your NEW phone: paste the code and restore.',
                style: AppTextStyles.dialogBody.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('backup_code_field'),
                controller: _code,
                minLines: 2,
                maxLines: 3,
                style: AppTextStyles.dialogBody.copyWith(fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Paste backup code (AMB1...)',
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.lavenderSurface,
                  suffixIcon: IconButton(
                    tooltip: 'Paste',
                    icon: const Icon(
                      Icons.content_paste_rounded,
                      color: AppColors.purplePrimary,
                    ),
                    onPressed: _paste,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.purpleBorder),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Center(
                child: GameButton(
                  label: _busy ? 'RESTORING...' : 'RESTORE',
                  width: 180,
                  height: 42,
                  fontSize: 15,
                  variant: GameButtonVariant.purple,
                  enabled: !_busy && _code.text.trim().isNotEmpty,
                  onPressed: _restore,
                ),
              ),
              if (_status != null) ...[
                const SizedBox(height: 10),
                Text(
                  _status!,
                  key: const ValueKey('backup_status'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.lilita(
                    fontSize: 12.5,
                    color: _statusIsError
                        ? AppColors.blockedRed
                        : AppColors.limeBottom,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Text('Close', style: AppTextStyles.textLink),
      ),
    );
  }
}
