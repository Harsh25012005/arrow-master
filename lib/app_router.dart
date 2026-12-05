import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/services/audio_service.dart';
import 'core/theme/app_animations.dart';
import 'features/achievements/achievements_screen.dart';
import 'features/album/album_screen.dart';
import 'features/challenge/challenge_screen.dart';
import 'features/event/event_screen.dart';
import 'features/friend/friend_code.dart';
import 'features/game/game_screen.dart';
import 'features/game/models/arrow_puzzle_models.dart';
import 'features/home/home_screen.dart';
import 'features/levels/classic_levels_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/rewards/daily_rewards/daily_rewards_screen.dart';
import 'features/rewards/prize_machine/prize_machine_screen.dart';
import 'features/rush/rush_screen.dart';
import 'features/shop/shop_screen.dart';
import 'features/spin/spin_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/worlds/worlds_screen.dart';

enum _TransitionKind { sharedAxisHorizontal, fadeThrough }

LocalKey? _lastPageTransitionKey;

/// Route observer coordinating menu music crossfades and strict gameplay mute
/// (only reacts to full [PageRoute] changes so modal dialogs never restart music).
class _GameMusicRouteObserver extends NavigatorObserver {
  void _syncRouteMusic(Route<dynamic>? route) {
    if (route is! PageRoute) return;
    final name = route.settings.name ?? '';
    if (name == 'game') {
      AudioService.instance.enterGameplay();
      return;
    }
    final track = switch (name) {
      'daily-rewards' => MusicTrack.rewardsLoop,
      'prize-machine' || 'spin' => MusicTrack.prizeLoop,
      _ => MusicTrack.menuTheme,
    };
    if (AudioService.instance.inGameplay) {
      AudioService.instance.exitGameplay(track);
    } else {
      AudioService.instance.playMusic(track);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _syncRouteMusic(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _syncRouteMusic(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _syncRouteMusic(newRoute);
  }
}

CustomTransitionPage<void> _buildPage({
  required GoRouterState state,
  required Widget child,
  required _TransitionKind kind,
  required String routeName,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    name: routeName,
    transitionDuration: AppDurations.pageTransition,
    reverseTransitionDuration: AppDurations.pageTransition,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      if (AppAnimations.reduceMotion(context)) {
        return pageChild;
      }

      if (animation.status == AnimationStatus.forward &&
          _lastPageTransitionKey != state.pageKey) {
        _lastPageTransitionKey = state.pageKey;
        AudioService.instance.playSfx('page_transition');
      }

      return switch (kind) {
        _TransitionKind.sharedAxisHorizontal => SharedAxisTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          transitionType: SharedAxisTransitionType.horizontal,
          child: pageChild,
        ),
        _TransitionKind.fadeThrough => FadeThroughTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          child: pageChild,
        ),
      };
    },
  );
}

GoRouter createAppRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    observers: <NavigatorObserver>[_GameMusicRouteObserver()],
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'splash',
          child: const SplashScreen(),
          kind: _TransitionKind.fadeThrough,
        ),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'home',
          child: const HomeScreen(),
          kind: _TransitionKind.fadeThrough,
        ),
      ),
      GoRoute(
        path: '/event',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'event',
          child: const EventScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/album',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'album',
          child: const AlbumScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/spin',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'spin',
          child: const SpinScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/rush',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'rush',
          child: const RushScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/game/event/:level',
        pageBuilder: (context, state) {
          final raw = state.pathParameters['level'] ?? '1';
          final levelNum = int.tryParse(raw) ?? 1;
          return _buildPage(
            state: state,
            routeName: 'game',
            child: GameScreen(levelNumber: levelNum, mode: GameMode.event),
            kind: _TransitionKind.sharedAxisHorizontal,
          );
        },
      ),
      GoRoute(
        path: '/challenge',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'challenge',
          child: const ChallengeScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/levels',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'levels',
          child: const ClassicLevelsScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/worlds',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'worlds',
          child: const WorldsScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/game/world/:level',
        pageBuilder: (context, state) {
          final raw = state.pathParameters['level'] ?? '1';
          final levelNum = int.tryParse(raw) ?? 1;
          return _buildPage(
            state: state,
            routeName: 'game',
            child: GameScreen(levelNumber: levelNum, mode: GameMode.world),
            kind: _TransitionKind.sharedAxisHorizontal,
          );
        },
      ),
      GoRoute(
        path: '/game/normal/:level',
        pageBuilder: (context, state) {
          final raw = state.pathParameters['level'] ?? '1';
          final levelNum = int.tryParse(raw) ?? 1;
          return _buildPage(
            state: state,
            routeName: 'game',
            child: GameScreen(levelNumber: levelNum, mode: GameMode.normal),
            kind: _TransitionKind.sharedAxisHorizontal,
          );
        },
      ),
      GoRoute(
        path: '/game/:level',
        pageBuilder: (context, state) {
          final raw = state.pathParameters['level'] ?? '1';
          if (raw.toLowerCase() == 'friend') {
            final code = FriendChallengeCode.parse(
              state.uri.queryParameters['code'] ?? '',
            );
            if (code != null) {
              return _buildPage(
                state: state,
                routeName: 'game',
                child: GameScreen(
                  levelNumber: code.level,
                  mode: code.mode,
                  isDaily: code.mode == GameMode.daily,
                  dailyDate: code.dailyDate,
                  friendCode: code,
                ),
                kind: _TransitionKind.sharedAxisHorizontal,
              );
            }
            return _buildPage(
              state: state,
              routeName: 'challenge',
              child: const ChallengeScreen(),
              kind: _TransitionKind.sharedAxisHorizontal,
            );
          }
          if (raw.toLowerCase() == 'daily') {
            final dateParam = state.uri.queryParameters['date'];
            final dailyDate = dateParam == null
                ? null
                : DateTime.tryParse(dateParam);
            return _buildPage(
              state: state,
              routeName: 'game',
              child: GameScreen(
                levelNumber: 0,
                isDaily: true,
                mode: GameMode.daily,
                dailyDate: dailyDate,
              ),
              kind: _TransitionKind.sharedAxisHorizontal,
            );
          }
          final levelNum = int.tryParse(raw) ?? 1;
          return _buildPage(
            state: state,
            routeName: 'game',
            child: GameScreen(levelNumber: levelNum, mode: GameMode.normal),
            kind: _TransitionKind.sharedAxisHorizontal,
          );
        },
      ),
      GoRoute(
        path: '/achievements',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'achievements',
          child: const AchievementsScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/daily-rewards',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'daily-rewards',
          child: const DailyRewardsScreen(),
          kind: _TransitionKind.fadeThrough,
        ),
      ),
      GoRoute(
        path: '/prize-machine',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'prize-machine',
          child: const PrizeMachineScreen(),
          kind: _TransitionKind.sharedAxisHorizontal,
        ),
      ),
      GoRoute(
        path: '/shop',
        pageBuilder: (context, state) {
          final tabParam = state.uri.queryParameters['tab']?.toLowerCase();
          final initialTab = switch (tabParam) {
            'keys' => ShopTab.keys,
            'style' => ShopTab.style,
            'extras' => ShopTab.extras,
            _ => ShopTab.themes,
          };
          return _buildPage(
            state: state,
            routeName: 'shop',
            child: ShopScreen(initialTab: initialTab),
            kind: _TransitionKind.fadeThrough,
          );
        },
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => _buildPage(
          state: state,
          routeName: 'profile',
          child: const ProfileScreen(),
          kind: _TransitionKind.fadeThrough,
        ),
      ),
    ],
  );
}
