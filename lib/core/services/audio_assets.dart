/// Single source of truth for all background music and sound effect asset
/// paths. Swap any track or sound by changing only its constant here.
abstract final class AudioAssets {
  AudioAssets._();

  // ---------------------------------------------------------------------------
  // Background Music (.ogg / .mp3, under 1.5 MB each, cheerful 86-98 BPM loops)
  // ---------------------------------------------------------------------------
  static const String menuPuzzleTheme =
      'assets/audio/music/menu_puzzle_theme.ogg';
  static const String rewardsBreezeLoop =
      'assets/audio/music/rewards_breeze_loop.ogg';
  static const String prizeCarnivalLoop =
      'assets/audio/music/prize_carnival_loop.ogg';

  // ---------------------------------------------------------------------------
  // Low-latency Sound Effects (WAV + Kenney 'Interface Sounds' OGG, CC0 —
  // see assets/audio/sfx/KENNEY_LICENSE.txt)
  // ---------------------------------------------------------------------------
  static const String sfxKeyCollect = 'assets/audio/sfx/key_collect.wav';
  static const String sfxBigPrize = 'assets/audio/sfx/big_prize.wav';
  static const String sfxButtonTap = 'assets/audio/sfx/button_tap.ogg';
  static const String sfxArrowMove = 'assets/audio/sfx/arrow_move.ogg';
  static const String sfxArrowBlocked = 'assets/audio/sfx/arrow_blocked.ogg';
  static const String sfxCoinCollect = 'assets/audio/sfx/coin_collect.wav';
  static const String sfxCoinCount = 'assets/audio/sfx/coin_count.wav';
  static const String sfxHeartBreak = 'assets/audio/sfx/heart_break.wav';
  static const String sfxHintUsed = 'assets/audio/sfx/hint_used.ogg';
  static const String sfxUndo = 'assets/audio/sfx/undo.ogg';
  static const String sfxLevelComplete = 'assets/audio/sfx/level_complete.wav';
  static const String sfxLevelFailed = 'assets/audio/sfx/level_failed.wav';
  static const String sfxStarPop = 'assets/audio/sfx/star_pop.wav';
  static const String sfxChestOpen = 'assets/audio/sfx/chest_open.wav';
  static const String sfxRewardClaimed = 'assets/audio/sfx/reward_claimed.wav';
  static const String sfxDialogOpen = 'assets/audio/sfx/dialog_open.ogg';
  static const String sfxDialogClose = 'assets/audio/sfx/dialog_close.ogg';
  static const String sfxPageTransition =
      'assets/audio/sfx/page_transition.wav';

  static const Map<String, String> allSfx = <String, String>{
    'button_tap': sfxButtonTap,
    'arrow_move': sfxArrowMove,
    'arrow_blocked': sfxArrowBlocked,
    'coin_collect': sfxCoinCollect,
    'coin_count': sfxCoinCount,
    'heart_break': sfxHeartBreak,
    'hint_used': sfxHintUsed,
    'undo': sfxUndo,
    'level_complete': sfxLevelComplete,
    'level_failed': sfxLevelFailed,
    'star_pop': sfxStarPop,
    'chest_open': sfxChestOpen,
    'reward_claimed': sfxRewardClaimed,
    'dialog_open': sfxDialogOpen,
    'dialog_close': sfxDialogClose,
    'page_transition': sfxPageTransition,
    'key_collect': sfxKeyCollect,
    'big_prize': sfxBigPrize,
  };
}
