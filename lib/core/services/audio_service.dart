import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:just_audio/just_audio.dart' as ja;

import '../theme/app_animations.dart';
import 'asset_availability_service.dart';
import 'audio_assets.dart';

/// Cheerful casual-puzzle background music tracks (menus/rewards only).
enum MusicTrack {
  menuTheme(AudioAssets.menuPuzzleTheme),
  rewardsLoop(AudioAssets.rewardsBreezeLoop),
  prizeLoop(AudioAssets.prizeCarnivalLoop);

  const MusicTrack(this.assetPath);
  final String assetPath;
}

/// Singleton audio engine combining `just_audio` (background music loops with
/// 1s cross-fade on menus and 400ms fade-out/stop during gameplay) and
/// `flutter_soloud` (RAM-decoded zero-latency fire-and-forget SFX).
class AudioService with WidgetsBindingObserver {
  AudioService._();

  static final AudioService instance = AudioService._();

  static const int _maxSimultaneousSfx = 6;
  static const Duration _gameFadeOutDuration = Duration(milliseconds: 400);

  final Map<String, AudioSource> _sfxSources = <String, AudioSource>{};
  final Map<MusicTrack, String> _musicAssets = <MusicTrack, String>{};
  final Map<String, int> _lastPlayedUs = <String, int>{};

  ja.AudioPlayer? _deckA;
  ja.AudioPlayer? _deckB;
  bool _useDeckA = true;
  MusicTrack? _currentTrack;
  MusicTrack _lastMenuTrack = MusicTrack.menuTheme;
  bool _inGameplay = false;
  // True whenever the app is not in the foreground. Music must never start or
  // keep playing while this is set.
  bool _inBackground = false;

  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  double _musicVolume = 0.4;
  double _sfxVolume = 0.7;

  Timer? _fadeTimer;
  bool _initialized = false;
  bool _soloudReady = false;
  bool _preloadComplete = false;
  bool _disposed = false;

  int _arrowComboIndex = 0;
  int _lastArrowMoveMs = 0;

  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled => _sfxEnabled;
  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;
  bool get inGameplay => _inGameplay;

  /// Initializes engine configuration synchronously-fast and registers
  /// lifecycle observer. Call [preloadAll] during Splash to decode all SFX.
  Future<void> init({
    bool musicEnabled = true,
    bool sfxEnabled = true,
    double musicVolume = 0.4,
    double sfxVolume = 0.7,
    bool registerObserver = true,
  }) async {
    _musicEnabled = musicEnabled;
    _sfxEnabled = sfxEnabled;
    _musicVolume = musicVolume.clamp(0.0, 1.0);
    _sfxVolume = sfxVolume.clamp(0.0, 1.0);

    if (_initialized) return;
    _initialized = true;
    _disposed = false;

    if (registerObserver) {
      WidgetsBinding.instance.addObserver(this);
    }

    await AssetAvailabilityService.instance.init();
    for (final track in MusicTrack.values) {
      if (AssetAvailabilityService.instance.hasAsset(track.assetPath)) {
        _musicAssets[track] = track.assetPath;
      }
    }

    await preloadAll();
  }

  /// Preloads and decodes all SFX into memory once via `flutter_soloud`.
  Future<void> preloadAll() async {
    if (_preloadComplete || _disposed) return;
    _preloadComplete = true;

    try {
      if (!SoLoud.instance.isInitialized) {
        await SoLoud.instance.init(
          bufferSize: 512,
          lowLatency: true,
        );
      }
      SoLoud.instance.setMaxActiveVoiceCount(_maxSimultaneousSfx);
      _soloudReady = true;
    } catch (_) {
      // Headless unit tests or unsupported audio targets fall back silently.
      _soloudReady = false;
      return;
    }

    for (final entry in AudioAssets.allSfx.entries) {
      if (!AssetAvailabilityService.instance.hasAsset(entry.value)) continue;
      try {
        final src = await SoLoud.instance.loadAsset(
          entry.value,
          mode: LoadMode.memory,
        );
        _sfxSources[entry.key] = src;
      } catch (_) {}
    }
  }

  double get _effectiveMusicTarget =>
      (_musicEnabled && !_inGameplay) ? _musicVolume : 0.0;

  ja.AudioPlayer? get _activeDeck => _useDeckA ? _deckA : _deckB;

  Future<ja.AudioPlayer?> _ensureDeck(bool deckA) async {
    try {
      if (deckA) {
        return _deckA ??= ja.AudioPlayer();
      } else {
        return _deckB ??= ja.AudioPlayer();
      }
    } catch (_) {
      return null;
    }
  }

  /// Plays or cross-fades to [track] over 1s when outside gameplay.
  Future<void> playMusic(MusicTrack track) async {
    if (_disposed) return;
    _lastMenuTrack = track;
    if (_inGameplay || _inBackground) return;
    if (_currentTrack == track && (_activeDeck?.playing ?? false)) {
      return;
    }
    _currentTrack = track;
    if (!_musicEnabled || _musicVolume <= 0.01) return;

    final assetPath = _musicAssets[track];
    if (assetPath == null) return;

    final outgoing = _activeDeck;
    _useDeckA = !_useDeckA;
    final incoming = await _ensureDeck(_useDeckA);
    if (incoming == null || _inGameplay || _disposed || _inBackground) return;

    try {
      await incoming.setAsset(assetPath);
      await incoming.setLoopMode(ja.LoopMode.one);
      await incoming.setVolume(0.0);
      // The app may have been closed while the track was loading.
      if (_inBackground || _inGameplay || _disposed) return;
      unawaited(incoming.play());
      _crossFade(outgoing: outgoing, incoming: incoming);
    } catch (_) {}
  }

  /// Called when entering the Game screen: locks gameplay silence, fades out
  /// background music cleanly over 400ms, and stops all music players.
  Future<void> enterGameplay() async {
    _inGameplay = true;
    await fadeOutMusic(duration: _gameFadeOutDuration, stopAfterFade: true);
  }

  /// Called only when leaving the Game screen back to menus: unlocks menu music
  /// and smoothly fades the appropriate menu track back in.
  Future<void> exitGameplay([MusicTrack? resumeTrack]) async {
    if (!_inGameplay && resumeTrack == null) return;
    _inGameplay = false;
    final target = resumeTrack ?? _lastMenuTrack;
    _currentTrack = null;
    await playMusic(target);
  }

  void _crossFade({ja.AudioPlayer? outgoing, required ja.AudioPlayer incoming}) {
    _fadeTimer?.cancel();
    const steps = 20;
    final stepMs = AppDurations.musicFade.inMilliseconds ~/ steps;
    var step = 0;
    final outgoingStart = _musicVolume;

    _fadeTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      if (_disposed || _inGameplay) {
        timer.cancel();
        return;
      }
      step++;
      final t = (step / steps).clamp(0.0, 1.0);
      final target = _effectiveMusicTarget;
      try {
        incoming.setVolume(target * t);
        if (outgoing != null) {
          outgoing.setVolume(outgoingStart * (1.0 - t));
        }
      } catch (_) {}

      if (step >= steps) {
        timer.cancel();
        if (outgoing != null && outgoing != incoming) {
          try {
            outgoing.stop();
          } catch (_) {}
        }
      }
    });
  }

  Future<void> stopMusic() async {
    _fadeTimer?.cancel();
    _currentTrack = null;
    try {
      await _deckA?.stop();
      await _deckB?.stop();
    } catch (_) {}
  }

  Future<void> fadeOutMusic({
    Duration duration = AppDurations.musicFade,
    bool stopAfterFade = false,
  }) async {
    _fadeTimer?.cancel();
    final active = _activeDeck;
    if (active == null) {
      if (stopAfterFade) await stopMusic();
      return;
    }
    const steps = 12;
    final stepMs = (duration.inMilliseconds ~/ steps).clamp(16, 120);
    final startVol = _musicEnabled ? _musicVolume : 0.0;
    if (startVol <= 0.01) {
      try {
        if (stopAfterFade) {
          await _deckA?.stop();
          await _deckB?.stop();
        } else {
          await active.pause();
        }
      } catch (_) {}
      return;
    }

    var step = 0;
    final completer = Completer<void>();
    _fadeTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) async {
      step++;
      final t = (step / steps).clamp(0.0, 1.0);
      try {
        await active.setVolume(startVol * (1.0 - t));
      } catch (_) {}
      if (step >= steps) {
        timer.cancel();
        try {
          if (stopAfterFade) {
            await _deckA?.stop();
            await _deckB?.stop();
            _currentTrack = null;
          } else {
            await active.pause();
          }
        } catch (_) {}
        if (!completer.isCompleted) completer.complete();
      }
    });
    return completer.future;
  }

  /// Synchronous fire-and-forget SFX playback via pre-decoded SoLoud memory
  /// sources so audio starts on the exact frame of the user's tap.
  void playSfx(String name, {double playbackRate = 1.0}) {
    if (_disposed || !_sfxEnabled || _sfxVolume <= 0 || !_soloudReady) return;
    final source = _sfxSources[name];
    if (source == null) return;

    // Deduplicate identical-frame rebuild bursts (keep rapid arrow taps instant)
    final nowUs = DateTime.now().microsecondsSinceEpoch;
    final minGapUs = name == 'coin_count' ? 90000 : 12000;
    final prevUs = _lastPlayedUs[name];
    if (prevUs != null && (nowUs - prevUs) < minGapUs) {
      return;
    }
    _lastPlayedUs[name] = nowUs;

    try {
      final handle = SoLoud.instance.play(
        source,
        volume: _sfxVolume,
      );
      if ((playbackRate - 1.0).abs() > 0.01) {
        SoLoud.instance.setRelativePlaySpeed(
          handle,
          playbackRate.clamp(0.6, 1.8),
        );
      }
    } catch (_) {}
  }

  /// Convenience helper with rising pitch for stars 1, 2, and 3.
  void playStarPop(int starIndex) {
    const rates = <double>[1.0, 1.12, 1.26];
    final rate = rates[starIndex.clamp(0, rates.length - 1)];
    playSfx('star_pop', playbackRate: rate);
  }

  /// Celebratory chime when collecting a golden key on the puzzle board.
  void playKeyCollect() {
    playSfx('key_collect');
  }

  /// Sparkling diamond jackpot fanfare in the Prize Machine.
  void playBigPrize() {
    playSfx('big_prize');
  }

  /// Gamified combo-escalating pop/chime when escaping consecutive arrows.
  void playArrowMove(String direction) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastArrowMoveMs < 2200) {
      _arrowComboIndex = (_arrowComboIndex + 1).clamp(0, 6);
    } else {
      _arrowComboIndex = 0;
    }
    _lastArrowMoveMs = nowMs;

    const pentatonicRates = <double>[
      1.00,
      1.06,
      1.12,
      1.19,
      1.26,
      1.33,
      1.42,
    ];
    playSfx('arrow_move', playbackRate: pentatonicRates[_arrowComboIndex]);
  }

  Future<void> setMusicVolume(double volume) async {
    _musicVolume = volume.clamp(0.0, 1.0);
    if (_fadeTimer != null) {
      _fadeTimer?.cancel();
      _fadeTimer = null;
      final inactive = _useDeckA ? _deckB : _deckA;
      try {
        await inactive?.stop();
      } catch (_) {}
    }
    if (_inGameplay) return;
    try {
      await _activeDeck?.setVolume(_effectiveMusicTarget);
    } catch (_) {}
    if (_musicEnabled &&
        _musicVolume > 0.01 &&
        !(_activeDeck?.playing ?? false)) {
      final track = _currentTrack ?? _lastMenuTrack;
      _currentTrack = null;
      await playMusic(track);
    }
  }

  Future<void> setSfxVolume(double volume) async {
    _sfxVolume = volume.clamp(0.0, 1.0);
  }

  Future<void> toggleMusic([bool? enabled]) async {
    final next = enabled ?? !_musicEnabled;
    if (next == _musicEnabled) return;
    _musicEnabled = next;
    if (!_musicEnabled) {
      await fadeOutMusic(stopAfterFade: true);
    } else if (!_inGameplay) {
      await playMusic(_lastMenuTrack);
    }
  }

  void toggleSfx([bool? enabled]) {
    _sfxEnabled = enabled ?? !_sfxEnabled;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _inBackground = false;
      if (_musicEnabled && !_inGameplay && !_disposed) {
        // A pause may have interrupted a cross-fade: settle on one deck.
        _fadeTimer?.cancel();
        _fadeTimer = null;
        final inactive = _useDeckA ? _deckB : _deckA;
        try {
          inactive?.stop();
        } catch (_) {}
        final active = _activeDeck;
        if (active != null && _currentTrack != null) {
          try {
            active.setVolume(_effectiveMusicTarget);
            active.play();
          } catch (_) {}
        } else {
          unawaited(playMusic(_lastMenuTrack));
        }
      }
      return;
    }

    // paused / inactive / hidden / detached: silence everything immediately.
    _inBackground = true;
    _fadeTimer?.cancel();
    _fadeTimer = null;
    for (final deck in [_deckA, _deckB]) {
      if (deck == null) continue;
      try {
        if (state == AppLifecycleState.detached) {
          deck.stop();
        } else {
          deck.pause();
        }
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _fadeTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (_soloudReady) {
      for (final src in _sfxSources.values) {
        try {
          await SoLoud.instance.disposeSource(src);
        } catch (_) {}
      }
      _sfxSources.clear();
      try {
        SoLoud.instance.deinit();
      } catch (_) {}
      _soloudReady = false;
    }
    try {
      await _deckA?.dispose();
      await _deckB?.dispose();
    } catch (_) {}
    _deckA = null;
    _deckB = null;
    _initialized = false;
    _preloadComplete = false;
  }
}
