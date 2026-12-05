import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../game/controllers/game_controller.dart';
import '../game/data/event_catalog.dart';
import '../game/data/world_catalog.dart';

/// Seasonal event hub: countdown, progress, reward preview and the event's
/// shapes, played in order (each cleared shape unlocks the next).
class EventScreen extends ConsumerWidget {
  const EventScreen({super.key, this.now});

  /// Override "now" (tests only).
  final DateTime? now;

  static String remainingLabel(Duration d) {
    if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h left';
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m left';
    return '${d.inMinutes}m left';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = now ?? DateTime.now();
    final ev = EventCatalog.activeAt(at);
    final extras = ref.watch(extrasProvider);

    return ScreenScaffold(
      edgeToEdgeBody: true,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/worlds');
          }
        },
      ),
      body: ev == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No event is running right now. Check back soon!',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.dialogBody,
                ),
              ),
            )
          : _EventBody(ev: ev, extras: extras, now: at),
    );
  }
}

class _EventBody extends StatelessWidget {
  const _EventBody({required this.ev, required this.extras, required this.now});

  final SeasonalEventDef ev;
  final ExtrasState extras;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final cleared = extras.clearedInEvent(ev.id);
    final done = cleared.length;
    final rewardClaimed = extras.eventRewardClaimed.contains(ev.id);
    // Next playable = first uncleared level.
    var next = 1;
    while (next <= ev.levelCount && cleared.contains(next)) {
      next++;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        children: [
          CyanTicketBanner(
            width: 220,
            height: 40,
            child: OutlinedArcadeText(
              'EVENT',
              style: AppTextStyles.bannerCyanLight,
              strokeColor: AppColors.cyanBannerBorder,
              strokeWidth: 3.0,
              shadowColor: AppColors.cyanBannerBorder,
              shadowOffset: const Offset(0, 1.5),
            ),
          ),
          const SizedBox(height: 14),
          EventHeroCard(
            ev: ev,
            done: done,
            now: now,
            rewardClaimed: rewardClaimed,
            onPlay: next <= ev.levelCount
                ? () => context.push('/game/event/${ev.levelId(next)}')
                : null,
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ev.levelCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, i) {
              final n = i + 1;
              final isCleared = cleared.contains(n);
              final playable = isCleared || n == next;
              return _EventShapeTile(
                key: ValueKey('event_shape_$n'),
                number: n,
                item: ev.itemFor(n),
                cleared: isCleared,
                playable: playable,
                isNext: n == next,
                onTap: () {
                  if (!playable) {
                    AudioService.instance.playSfx('arrow_blocked');
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Clear shape ${n - 1} first!',
                            style: AppTextStyles.lilita(
                              fontSize: 13.5,
                              color: AppColors.white,
                            ),
                          ),
                          backgroundColor: AppColors.purplePrimary,
                          duration: const Duration(milliseconds: 1300),
                        ),
                      );
                    return;
                  }
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  context.push('/game/event/${ev.levelId(n)}');
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Gradient event card (also used on the Worlds page as the event entry).
class EventHeroCard extends StatelessWidget {
  const EventHeroCard({
    super.key,
    required this.ev,
    required this.done,
    required this.now,
    required this.rewardClaimed,
    this.onPlay,
    this.playLabel = 'PLAY',
  });

  final SeasonalEventDef ev;
  final int done;
  final DateTime now;
  final bool rewardClaimed;
  final VoidCallback? onPlay;
  final String playLabel;

  @override
  Widget build(BuildContext context) {
    final featured = ev.items[(done).clamp(0, ev.levelCount - 1)];
    return Container(
      decoration: BoxDecoration(
        color: ev.gradientBottom,
        borderRadius: BorderRadius.circular(26),
      ),
      padding: const EdgeInsets.only(bottom: 5),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [ev.gradientTop, ev.gradientBottom],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.white, width: 2.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(ev.icon, size: 12, color: AppColors.white),
                          const SizedBox(width: 4),
                          Text(
                            EventScreen.remainingLabel(ev.remaining(now)),
                            style: AppTextStyles.lilita(
                              fontSize: 11,
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      ev.name,
                      maxLines: 1,
                      style: AppTextStyles.lilita(
                        fontSize: 22,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  Text(
                    rewardClaimed
                        ? 'Complete! ${ev.rewardThemeName} arrows unlocked'
                        : 'Clear all ${ev.levelCount}: ${ev.rewardThemeName} arrows + ${GameController.eventCompleteCoinReward} coins',
                    style: AppTextStyles.lilita(
                      fontSize: 11.5,
                      color: AppColors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: done / ev.levelCount,
                      minHeight: 8,
                      backgroundColor: AppColors.white.withValues(alpha: 0.3),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$done / ${ev.levelCount} shapes',
                    style: AppTextStyles.lilita(
                      fontSize: 11.5,
                      color: AppColors.white,
                    ),
                  ),
                  if (onPlay != null) ...[
                    const SizedBox(height: 8),
                    GameButton(
                      label: playLabel,
                      width: 120,
                      height: 40,
                      fontSize: 17,
                      variant: GameButtonVariant.green,
                      pulse: true,
                      onPressed: onPlay,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 86,
              height: 86,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(22),
              ),
              child: CustomPaint(
                painter: ItemVectorPainter(
                  layers: featured.layers,
                  aspectRatio: featured.aspectRatio,
                  fullColor: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventShapeTile extends StatelessWidget {
  const _EventShapeTile({
    super.key,
    required this.number,
    required this.item,
    required this.cleared,
    required this.playable,
    required this.isNext,
    required this.onTap,
  });

  final int number;
  final ItemDef item;
  final bool cleared;
  final bool playable;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = cleared
        ? AppColors.limePrimary
        : (isNext ? AppColors.cyanBannerBorder : AppColors.lineBorder);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: border,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.only(bottom: 3),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: 2),
          ),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: ItemVectorPainter(
                          layers: item.layers,
                          aspectRatio: item.aspectRatio,
                          fullColor: cleared,
                          mutedColor: const Color(0x334FA8E8),
                        ),
                      ),
                    ),
                    if (!playable)
                      const Center(
                        child: Icon(
                          Icons.lock_rounded,
                          color: AppColors.purpleMuted,
                          size: 20,
                        ),
                      ),
                    if (cleared)
                      const Positioned(
                        top: 0,
                        right: 0,
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.limePrimary,
                          size: 18,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  playable ? item.name : '$number',
                  style: AppTextStyles.lilita(
                    fontSize: 12,
                    color: playable
                        ? AppColors.purpleDeep
                        : AppColors.purpleMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
