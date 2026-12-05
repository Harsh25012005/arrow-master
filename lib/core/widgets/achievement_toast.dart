import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_animations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../features/achievements/achievements_models.dart';

/// Shows a non-blocking root-overlay banner ("Achievement unlocked") anchored
/// cleanly near the top HUD/safe inset without covering active board snakes.
void showAchievementUnlockedToast(
  BuildContext context,
  AchievementDef achievement, {
  String? localizedTitle,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null || !overlay.mounted) return;

  late OverlayEntry entry;
  var removed = false;
  void removeEntry() {
    if (!removed && entry.mounted) {
      removed = true;
      entry.remove();
    }
  }

  entry = OverlayEntry(
    builder: (ctx) => _AchievementToastWidget(
      title: localizedTitle ?? achievement.defaultTitle,
      rewardCoins: achievement.rewardCoins,
      rewardGems: achievement.rewardGems,
      onDone: removeEntry,
    ),
  );
  overlay.insert(entry);
}

class _AchievementToastWidget extends StatefulWidget {
  const _AchievementToastWidget({
    required this.title,
    required this.rewardCoins,
    required this.rewardGems,
    required this.onDone,
  });

  final String title;
  final int rewardCoins;
  final int rewardGems;
  final VoidCallback onDone;

  @override
  State<_AchievementToastWidget> createState() =>
      _AchievementToastWidgetState();
}

class _AchievementToastWidgetState extends State<_AchievementToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
    )..forward();

    _holdTimer = Timer(const Duration(milliseconds: 2400), () async {
      if (!mounted) {
        widget.onDone();
        return;
      }
      await _ctrl.reverse();
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top + 6;
    final reduce = AppAnimations.reduceMotion(context);
    return Positioned(
      top: topPad,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: SlideTransition(
          position: Tween<Offset>(
            begin: reduce ? Offset.zero : const Offset(0, -1.2),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
          ),
          child: FadeTransition(
            opacity: _ctrl,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.purplePrimary, AppColors.purpleDeep],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.goldKeyTop, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x44000000),
                      offset: Offset(0, 4),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: AppColors.goldKeyTop,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ACHIEVEMENT UNLOCKED',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.lilita(
                              fontSize: 10,
                              color: AppColors.goldKeyTop,
                              letterSpacing: 0.9,
                            ),
                          ),
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.lilita(
                              fontSize: 15,
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
