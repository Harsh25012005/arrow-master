import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../dialogs/simple_reward_dialog.dart';
import '../friend/friend_code.dart';
import '../game/controllers/game_controller.dart';
import '../game/data/world_catalog.dart';

/// Daily Challenge hub: today's puzzle card, the current solve streak, and a
/// month calendar where solved days are ticked and missed days of this month
/// can still be played (for a smaller reward).
class ChallengeScreen extends ConsumerStatefulWidget {
  const ChallengeScreen({super.key, this.now});

  /// Override "today" (tests only).
  final DateTime? now;

  @override
  ConsumerState<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends ConsumerState<ChallengeScreen> {
  static const List<String> _monthNames = <String>[
    'JANUARY',
    'FEBRUARY',
    'MARCH',
    'APRIL',
    'MAY',
    'JUNE',
    'JULY',
    'AUGUST',
    'SEPTEMBER',
    'OCTOBER',
    'NOVEMBER',
    'DECEMBER',
  ];

  Timer? _ticker;
  final TextEditingController _codeCtrl = TextEditingController();

  /// Monthly chest milestones (solved days); the last one is the full month.
  static const List<int> _milestones = <int>[7, 14, 30];

  static String _monthKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  /// Days needed for milestone [m] in a month of [daysInMonth] days.
  static int _needed(int m, int daysInMonth) => math.min(m, daysInMonth);

  Future<void> _claimChest(int milestone, DateTime today) async {
    final extras = ref.read(extrasProvider.notifier);
    final key = '${_monthKey(today)}:$milestone';
    if (ref.read(extrasProvider).calendarClaims.contains(key)) return;
    await extras.markCalendarClaim(key);
    final storage = ref.read(storageProvider.notifier);
    final String reward;
    switch (milestone) {
      case 7:
        await storage.addCoins(100);
        reward = '+100 coins';
      case 14:
        await storage.addGems(10);
        reward = '+10 gems';
      default:
        await storage.addKeys(1);
        await storage.addCoins(200);
        reward = '+1 key  •  +200 coins';
    }
    if (!mounted) return;
    await showSimpleRewardDialog(
      context: context,
      title: 'CHEST OPENED',
      subLabel:
          '${_needed(milestone, DateTime(today.year, today.month + 1, 0).day)} DAYS SOLVED',
      artwork: const ChestArtwork(width: 70, height: 58, isOpen: true),
      message: reward,
    );
  }

  void _playFriendCode() {
    final code = FriendChallengeCode.parse(_codeCtrl.text);
    if (code == null) {
      AudioService.instance.playSfx('arrow_blocked');
      _snack('That code doesn\'t look right. Example: AM-C42N-083');
      return;
    }
    FocusScope.of(context).unfocus();
    AudioService.instance.playSfx('button_tap');
    context.push('/game/friend?code=${Uri.encodeComponent(code.encode())}');
  }

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.menuTheme);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  String _countdown() {
    final now = _now;
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final diff = tomorrow.difference(now);
    final h = diff.inHours.toString().padLeft(2, '0');
    final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Consecutive solved days ending today (or yesterday if today is unsolved).
  int _streak(PlayerProgressState p) {
    var day = DateTime(_now.year, _now.month, _now.day);
    if (!p.isDailyChallengeDone(PlayerProgressState.dateKey(day))) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (p.isDailyChallengeDone(PlayerProgressState.dateKey(day))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  void _play(DateTime day) {
    HapticService.instance.light();
    final key = PlayerProgressState.dateKey(day);
    context.push('/game/daily?date=$key');
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storageProvider);
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = PlayerProgressState.dateKey(today);
    final todayDone = progress.isDailyChallengeDone(todayKey);
    final saved = progress.savedBoard;
    final todayResume =
        saved != null && saved.isDaily && saved.dailyDateKey == todayKey;
    final todayItem = CategoryCatalog.itemForDaily(today);
    final streak = _streak(progress);
    final extras = ref.watch(extrasProvider);
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    final solvedThisMonth =
        [
              for (var d = 1; d <= today.day; d++)
                DateTime(today.year, today.month, d),
            ]
            .where(
              (d) =>
                  progress.isDailyChallengeDone(PlayerProgressState.dateKey(d)),
            )
            .length;
    final monthKey = _monthKey(today);
    if (solvedThisMonth >= daysInMonth &&
        !extras.perfectMonths.contains(monthKey)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            ref.read(extrasProvider.notifier).markPerfectMonth(monthKey),
          );
        }
      });
    }

    return ScreenScaffold(
      edgeToEdgeBody: true,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          children: [
            CyanTicketBanner(
              width: 220,
              height: 40,
              child: OutlinedArcadeText(
                'CHALLENGE',
                style: AppTextStyles.bannerCyanLight,
                strokeColor: AppColors.cyanBannerBorder,
                strokeWidth: 3.0,
                shadowColor: AppColors.cyanBannerBorder,
                shadowOffset: const Offset(0, 1.5),
              ),
            ),
            const SizedBox(height: 14),
            _TodayCard(
              itemName: todayItem.name,
              itemArt: ItemVectorPainter(
                layers: todayItem.layers,
                aspectRatio: todayItem.aspectRatio,
                fullColor: true,
              ),
              done: todayDone,
              resume: todayResume,
              countdown: _countdown(),
              onPlay: () => _play(today),
            ),
            const SizedBox(height: 12),
            _StreakBar(
              streak: streak,
              solvedThisMonth: solvedThisMonth,
              daysSoFar: today.day,
            ),
            const SizedBox(height: 12),
            _CalendarCard(
              title: '${_monthNames[today.month - 1]} ${today.year}',
              today: today,
              isDone: (d) =>
                  progress.isDailyChallengeDone(PlayerProgressState.dateKey(d)),
              onTapDay: (d) {
                final key = PlayerProgressState.dateKey(d);
                if (d.isAfter(today)) {
                  AudioService.instance.playSfx('arrow_blocked');
                  _snack('This puzzle unlocks on day ${d.day}!');
                  return;
                }
                if (progress.isDailyChallengeDone(key)) {
                  AudioService.instance.playSfx('button_tap');
                  _snack('Day ${d.day} is already solved!');
                  return;
                }
                AudioService.instance.playSfx('button_tap');
                _play(d);
              },
            ),
            const SizedBox(height: 10),
            Text(
              "Today's puzzle: +150 coins  •  Missed days: +${GameController.pastDailyCoinReward} coins",
              textAlign: TextAlign.center,
              style: AppTextStyles.dialogBody.copyWith(fontSize: 11.5),
            ),
            const SizedBox(height: 14),
            _MonthlyChests(
              solved: solvedThisMonth,
              daysInMonth: daysInMonth,
              milestones: _milestones,
              claimed: (m) => extras.calendarClaims.contains('$monthKey:$m'),
              perfectMonths: extras.perfectMonths.length,
              onClaim: (m) => _claimChest(m, today),
            ),
            const SizedBox(height: 14),
            _FriendCodeCard(controller: _codeCtrl, onPlay: _playFriendCode),
          ],
        ),
      ),
    );
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            text,
            style: AppTextStyles.lilita(fontSize: 13.5, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1500),
        ),
      );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.itemName,
    required this.itemArt,
    required this.done,
    required this.resume,
    required this.countdown,
    required this.onPlay,
  });

  final String itemName;
  final CustomPainter itemArt;
  final bool done;
  final bool resume;
  final String countdown;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.pinkRibbonFold,
        borderRadius: BorderRadius.circular(26),
      ),
      padding: const EdgeInsets.only(bottom: 5),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.pinkRibbonTop, AppColors.pinkRibbonBottom],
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
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      "TODAY'S PUZZLE",
                      style: AppTextStyles.lilita(
                        fontSize: 11,
                        color: AppColors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      itemName.toUpperCase(),
                      maxLines: 1,
                      style: AppTextStyles.lilita(
                        fontSize: 26,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  Text(
                    done ? 'Solved! Next in $countdown' : 'Ends in $countdown',
                    style: AppTextStyles.lilita(
                      fontSize: 12,
                      color: AppColors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GameButton(
                    label: done ? 'DONE' : (resume ? 'RESUME' : 'PLAY'),
                    width: 128,
                    height: 42,
                    fontSize: 17,
                    variant: done
                        ? GameButtonVariant.purple
                        : GameButtonVariant.green,
                    pulse: !done,
                    enabled: !done,
                    onPressed: done ? null : onPlay,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 96,
              height: 96,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(painter: itemArt),
                  if (done)
                    const Align(
                      alignment: Alignment.bottomRight,
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.limeBottom,
                        size: 24,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakBar extends StatelessWidget {
  const _StreakBar({
    required this.streak,
    required this.solvedThisMonth,
    required this.daysSoFar,
  });

  final int streak;
  final int solvedThisMonth;
  final int daysSoFar;

  @override
  Widget build(BuildContext context) {
    Widget stat(Widget icon, String value, String label) => Expanded(
      child: Row(
        children: [
          icon,
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppTextStyles.lilita(
                    fontSize: 18,
                    color: AppColors.purpleDeep,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    style: AppTextStyles.lilita(
                      fontSize: 10.5,
                      color: AppColors.purpleMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.purpleBorder, width: 1.5),
      ),
      child: Row(
        children: [
          stat(
            const StreakFlameArtwork(size: 30),
            '$streak',
            streak == 1 ? 'DAY STREAK' : 'DAYS STREAK',
          ),
          Container(width: 1.5, height: 34, color: AppColors.lineBorder),
          const SizedBox(width: 12),
          stat(
            const Icon(
              Icons.event_available_rounded,
              size: 28,
              color: AppColors.purplePrimary,
            ),
            '$solvedThisMonth / $daysSoFar',
            'SOLVED THIS MONTH',
          ),
        ],
      ),
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.title,
    required this.today,
    required this.isDone,
    required this.onTapDay,
  });

  final String title;
  final DateTime today;
  final bool Function(DateTime day) isDone;
  final ValueChanged<DateTime> onTapDay;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(today.year, today.month, 1);
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    final leading = first.weekday - 1; // Monday-first grid
    final cellCount = ((leading + daysInMonth + 6) ~/ 7) * 7;
    const weekdays = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.purplePrimary,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: const EdgeInsets.only(bottom: 12),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.purplePrimary, width: 2.5),
        ),
        child: Column(
          children: [
            // Calendar header strip with binder rings (matches the Daily tile).
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(
                gradient: AppColors.pinkRibbonFrontGradient,
                borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
              ),
              child: Center(
                child: OutlinedArcadeText(
                  title,
                  style: AppTextStyles.lilita(
                    fontSize: 18,
                    color: AppColors.white,
                    letterSpacing: 1.0,
                  ),
                  strokeColor: AppColors.pinkRibbonFold,
                  strokeWidth: 3.0,
                  shadowColor: AppColors.pinkRibbonFold,
                  shadowOffset: const Offset(0, 1.5),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final d in weekdays)
                        Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: AppTextStyles.lilita(
                                fontSize: 12,
                                color: AppColors.purpleMuted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cellCount,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                        ),
                    itemBuilder: (context, index) {
                      final dayNum = index - leading + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) {
                        return const SizedBox.shrink();
                      }
                      final day = DateTime(today.year, today.month, dayNum);
                      return _DayCell(
                        key: ValueKey('challenge_day_$dayNum'),
                        day: dayNum,
                        isToday: dayNum == today.day,
                        isFuture: day.isAfter(today),
                        isDone: isDone(day),
                        onTap: () => onTapDay(day),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 6,
              children: [
                _Legend(color: AppColors.limePrimary, label: 'Solved'),
                _Legend(color: AppColors.pinkHintBtn, label: 'Today'),
                _Legend(color: AppColors.lavenderSurface, label: 'Missed'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.isToday,
    required this.isFuture,
    required this.isDone,
    required this.onTap,
  });

  final int day;
  final bool isToday;
  final bool isFuture;
  final bool isDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (isDone) {
      bg = AppColors.limePrimary;
      fg = AppColors.white;
    } else if (isToday) {
      bg = AppColors.pinkHintBtn;
      fg = AppColors.white;
    } else if (isFuture) {
      bg = AppColors.softSurface;
      fg = AppColors.purpleMuted.withValues(alpha: 0.45);
    } else {
      bg = AppColors.lavenderSurface;
      fg = AppColors.purpleInk;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: isToday
              ? Border.all(color: AppColors.purplePrimary, width: 2.2)
              : null,
          boxShadow: isDone || isToday
              ? const [
                  BoxShadow(
                    color: Color(0x22141B34),
                    offset: Offset(0, 2),
                    blurRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text('$day', style: AppTextStyles.lilita(fontSize: 14, color: fg)),
            if (isDone)
              const Positioned(
                right: 2,
                bottom: 1,
                child: Icon(
                  Icons.check_rounded,
                  size: 12,
                  color: AppColors.white,
                ),
              ),
            if (isFuture)
              Positioned(
                right: 2,
                bottom: 2,
                child: Icon(
                  Icons.lock_rounded,
                  size: 9,
                  color: AppColors.purpleMuted.withValues(alpha: 0.45),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.purpleBorder, width: 1),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.lilita(
            fontSize: 11,
            color: AppColors.purpleMuted,
          ),
        ),
      ],
    );
  }
}

class _MonthlyChests extends StatelessWidget {
  const _MonthlyChests({
    required this.solved,
    required this.daysInMonth,
    required this.milestones,
    required this.claimed,
    required this.perfectMonths,
    required this.onClaim,
  });

  final int solved;
  final int daysInMonth;
  final List<int> milestones;
  final bool Function(int milestone) claimed;
  final int perfectMonths;
  final ValueChanged<int> onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.purpleBorder, width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'MONTHLY CHESTS',
                  style: AppTextStyles.lilita(
                    fontSize: 15,
                    color: AppColors.purpleDeep,
                  ),
                ),
              ),
              Icon(
                Icons.workspace_premium_rounded,
                size: 18,
                color: perfectMonths > 0
                    ? AppColors.goldKeyBottom
                    : AppColors.purpleMuted.withValues(alpha: 0.4),
              ),
              const SizedBox(width: 3),
              Text(
                'PERFECT MONTHS: $perfectMonths',
                style: AppTextStyles.lilita(
                  fontSize: 11,
                  color: AppColors.purpleMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final m in milestones)
                Expanded(
                  child: _ChestTile(
                    key: ValueKey('month_chest_$m'),
                    label: m >= 30 ? 'ALL MONTH' : '$m DAYS',
                    needed: math.min(m, daysInMonth),
                    solved: solved,
                    claimed: claimed(m),
                    onClaim: () => onClaim(m),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChestTile extends StatelessWidget {
  const _ChestTile({
    super.key,
    required this.label,
    required this.needed,
    required this.solved,
    required this.claimed,
    required this.onClaim,
  });

  final String label;
  final int needed;
  final int solved;
  final bool claimed;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final ready = solved >= needed && !claimed;
    return GestureDetector(
      onTap: ready ? onClaim : null,
      child: Column(
        children: [
          Opacity(
            opacity: (ready || claimed) ? 1.0 : 0.55,
            child: ChestArtwork(width: 52, height: 44, isOpen: claimed),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.lilita(
              fontSize: 11.5,
              color: AppColors.purpleDeep,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: claimed
                  ? AppColors.limePrimary
                  : (ready ? AppColors.pinkHintBtn : AppColors.lavenderSurface),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              claimed
                  ? 'OPENED'
                  : (ready ? 'CLAIM!' : '${math.min(solved, needed)}/$needed'),
              style: AppTextStyles.lilita(
                fontSize: 11,
                color: (claimed || ready)
                    ? AppColors.white
                    : AppColors.purplePrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendCodeCard extends StatelessWidget {
  const _FriendCodeCard({required this.controller, required this.onPlay});

  final TextEditingController controller;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.purpleBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.group_rounded,
                color: AppColors.purplePrimary,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                'FRIEND CHALLENGE',
                style: AppTextStyles.lilita(
                  fontSize: 15,
                  color: AppColors.purpleDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            "Enter a friend's code to play their exact board and beat their time.",
            style: AppTextStyles.dialogBody.copyWith(fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('friend_code_field'),
                  controller: controller,
                  textCapitalization: TextCapitalization.characters,
                  style: AppTextStyles.lilita(
                    fontSize: 15,
                    color: AppColors.purpleDeep,
                  ),
                  decoration: InputDecoration(
                    hintText: 'AM-C42N-083',
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.purpleBorder,
                      ),
                    ),
                  ),
                  onSubmitted: (_) => onPlay(),
                ),
              ),
              const SizedBox(width: 8),
              GameButton(
                label: 'PLAY',
                width: 84,
                height: 40,
                fontSize: 15,
                variant: GameButtonVariant.green,
                onPressed: onPlay,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
