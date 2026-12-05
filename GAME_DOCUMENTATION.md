# Arrow Master — Complete Game & Technical Documentation

**Arrow Master** is a mobile directional arrow-escape puzzle game built with Flutter (`com.arrowmaster.arrow_master`, Android SDK 36 target / SDK 37 compile, 16 KB ELF page-size ready). Across **26 themed Categories × 10 Shape Items × 4 Levels = 1,040 handcrafted silhouette-packed campaign levels** plus a rotating **Daily Puzzle**, players clear densely packed directional polyline arrows from grid dots inside recognizable silhouettes while managing hearts, keys, coins, gems, boosters, achievements, and cosmetics.

---

## 1. Core Gameplay & Puzzle Mechanics

- **Game Modes (`GameMode`: `normal`, `world`, `daily`)**:
  - **Normal Mode (`/game/:level`)**: Launched from `HomeScreen` (`CONTINUE` / `LEVEL XX`), generating classic full rectangular `cols x rows` dot-grid arrow mazes (`5x6` to `16x20`) with independent progression (`am_normal_unlocked_level`, `am_normal_stars_packed`, `am_normal_keys_packed`).
  - **World Mode (`/game/world/:level`)**: Launched from `WorldsScreen`, rendering the **260** themed vector silhouettes across **26 Categories × 10 Items × 4 Levels = 1,040** campaign boards (`am_unlocked_level`, `am_stars_packed`, `am_keys_collected_packed`).
  - **Daily Puzzle (`/game/daily`)**: Rotating daily vector-silhouette challenge (`DAILY PUZZLE`) with zero golden key spawns.
- **Dot-Grid Silhouette & Rectangular Boards**:
  - Every Normal, World, and Daily puzzle renders a crisp rectangular dot grid (`CustomPainter`, light grey-blue intersection dots) filled completely with **0 empty gaps** (`0` interior holes, `0` single-cell stubs).
  - Every cell inside the active region belongs to an arrow path of length `>= 2` (polyline with 90° turns, rounded caps/joins, dark navy/theme strokes, and solid directional arrowheads).
  - Paths never cross or overlap; each grid dot belongs to at most one arrow.
- **Snake Escape Animation & Controls**:
  - Tapping a free arrow triggers a crisp scale pulse (`120ms`), plays its audio cue + light haptic, and slides the arrow forward along an extended `PathMetric` window (`[offset, offset + arrowLength]`) so the tail follows every bend the head carved until leaving the viewport.
  - Speed is governed by `AppDurations.arrowEscapeCellsPerSecond` (`7.0` cells/sec, clamped `800ms–1500ms`) with a gentle ease-in curve. Multiple arrows can animate simultaneously.
  - Tapping a blocked arrow nudges the head `0.3` cells forward (`200ms`), flashes a red tint, springs back (`250ms`), triggers `arrow_blocked` audio + medium haptic, and deducts **1 Heart** on every blocked tap.
  - Pinch-to-zoom & pan (`InteractiveViewer`, clamped viewport with double-tap reset to `1.0x`), **Zoom Toggle**, **Rule Preview** (`showRules`), **Undo**, and **Hint** (highlights and auto-nudges a guaranteed free arrow).
- **Golden Key (Once Per Level)**:
  - Each Normal and World level has at most **1** collectible golden key embedded along a designated arrow (`keyArrowId`) until collected.
  - Once collected, the level ID is persisted immediately in its mode's key bitmask (`am_normal_keys_packed` or `am_keys_collected_packed` in `SharedPreferences`), stripping the key from future replays, restarts, retries, or `arrowLevel.withoutKey()` restores. Daily Puzzles never spawn keys (`dailyHasKey = false`).
- **Mid-Level Auto-Save & Resume**:
  - `SavedGameSession` persists the current board state (level or daily date, `GameMode`, seed, removed arrow IDs, hearts, score, move history for undo, key status, hints used) immediately after valid moves and app lifecycle pause/detached events.
  - Returning to `HomeScreen` (`CONTINUE`) or selecting an in-progress World level in `WorldsScreen` shows `RESUME`. Saves clear cleanly on win, fail, restart, or starting a different level.

---

## 2. Campaign Structure: 26 Categories × 260 Items × 1,040 Levels

### Vector Unit-Box Shape DSL (`lib/features/game/data/shape_dsl.dart`)
All **260** item silhouettes are built procedurally from normalized `[0..1]` unit-box vector geometry instead of hardcoded string grids:
- Sealed `ShapeOp` primitives: `CircleOp`, `EllipseOp`, `RectOp`, `RRectOp`, `TriangleOp`, `PolygonOp`, `CapsuleOp`, `UnionOp`, `CutoutMaskOp`.
- `ShapeDslRasterizer.rasterizeSolid` normalizes silhouettes into `[0.09..0.91]`, preserves aspect ratio, flood-fills interior holes (`0` holes), retains the largest 4-connected region, prunes 1-cell dead-end stubs (`0` stubs), and guarantees `>= 2`-cell arrow path coverability (`findMin2PathCover`) across both minimum and maximum target grid dimensions.
- `ItemVectorPainter` renders unlocked/completed item cards in crisp dark outlines + multi-layer vibrant colors (`4/4` cleared), or muted grey silhouettes when incomplete (`< 4/4`).

### Complete 26-Category Roster (`world_catalog.dart`, `item_shapes_part1.dart`, `item_shapes_part2.dart`)
| Cat | Name | Items (10 per Category) | Levels |
|---|---|---|---|
| 1 | Fruits | Apple, Pear, Strawberry, Cherry, Banana, Pineapple, Watermelon, Orange, Lemon, Grapes | 1–40 |
| 2 | Animals | Cat, Dog, Rabbit, Bear, Owl, Frog, Turtle, Elephant, Penguin, Fox | 41–80 |
| 3 | Sea Life | Whale, Fish, Dolphin, Octopus, Crab, Shark, Starfish, Seahorse, Jellyfish, Shell | 81–120 |
| 4 | Insects & Bugs | Butterfly, Ladybug, Bee, Snail, Dragonfly, Ant, Caterpillar, Beetle, Moth, Firefly | 121–160 |
| 5 | Nature & Trees | Pine Tree, Oak Tree, Leaf, Mushroom, Flower, Cactus, Clover, Acorn, Tulip, Palm Tree | 161–200 |
| 6 | Weather & Sky | Sun, Cloud, Moon, Lightning, Raindrop, Snowman, Tornado, Rainbow, Umbrella, Comet | 201–240 |
| 7 | Sweet Treats | Ice Cream, Cupcake, Lollipop, Candy Cane, Cake Slice, Popsicle, Cookie, Muffin, Pie Slice, Chocolate | 241–280 |
| 8 | Food & Kitchen | Burger, Pizza Slice, Fries, Coffee Mug, Teapot, Spoon, Fork, Frying Pan, Milk Bottle, Croissant | 281–320 |
| 9 | Shapes & Gems | Heart, Star, Diamond, Hexagon, Shield, Crown, Arrow, Bell, Hourglass, Crystal | 321–360 |
| 10 | Vehicles | Car, Truck, Bus, Train, Airplane, Rocket, Sailboat, Submarine, Helicopter, Scooter | 361–400 |
| 11 | Space & Sci-Fi | Saturn, UFO, Helmet, Satellite, Telescope, Alien, Crater Moon, Starship, Ray Gun, Meteor | 401–440 |
| 12 | Music & Sound | Guitar, Music Note, Headphones, Microphone, Drum, Trumpet, Saxophone, Speaker, Piano, Vinyl Disc | 441–480 |
| 13 | Sports & Games | Trophy, Soccer Ball, Basketball, Baseball Bat, Tennis Racket, Bowling Pin, Dumbbell, Whistle, Chess Rook, Dice | 481–520 |
| 14 | Home & Cozy | House, Armchair, Lamp, Clock, Bed, Door, Key, Bathtub, Vase, Chair | 521–560 |
| 15 | Fashion & Style | T-Shirt, Sneaker, Sun Hat, Glasses, Backpack, Necktie, Dress, Handbag, Mitten, Bowtie | 561–600 |
| 16 | Tools & Craft | Hammer, Wrench, Screwdriver, Saw, Axe, Paintbrush, Scissors, Flashlight, Magnet, Padlock | 601–640 |
| 17 | School & Office | Pencil, Book, Grad Cap, Ruler, Envelope, Briefcase, Folder, Pushpin, Notebook, Globe | 641–680 |
| 18 | Tech & Gadgets | Phone, Laptop, Camera, Gamepad, Robot, Battery, TV Screen, Smartwatch, Mouse, USB Drive | 681–720 |
| 19 | Landmarks | Lighthouse, Castle, Pagoda, Windmill, Pyramid, Tower, Tent, Igloo, Bridge, Barn | 721–760 |
| 20 | Birds & Wings | Duck, Eagle, Swan, Toucan, Flamingo, Rooster, Dove, Pigeon, Feather, Peacock | 761–800 |
| 21 | Veggies & Farm | Carrot, Corn, Eggplant, Broccoli, Bell Pepper, Pumpkin, Tomato, Turnip, Pea Pod, Chili | 801–840 |
| 22 | Fantasy & Magic | Wizard Hat, Potion, Magic Wand, Sword, Dragon Wing, Chest, Crystal Ball, Ghost, Genie Lamp, Cauldron | 841–880 |
| 23 | Ocean & Pirates | Anchor, Pirate Ship, Compass, Trident, Pearl, Ship Wheel, Spyglass, Buoy, Island, Scroll Map | 881–920 |
| 24 | Camping & Trail | Pine Cone, Campfire, Binoculars, Canteen, Lantern, Mountain, Kayak, Hiking Boot, Log, Signpost | 921–960 |
| 25 | Celebration | Gift Box, Balloon, Party Hat, Bells, Candle, Stocking, Mask, Ribbon Bow, Firework, Medallion | 961–1000 |
| 26 | Myth & Crown | Wing, Phoenix, Scepter, Crest, Chalice, Rune Tablet, Spire, Monolith, Royal Crown, Zenith | 1001–1040 |

### Level Generation & Progressive Difficulty (`lib/features/game/data/level_repository.dart`)
- **Disk Cache**: `_kDiskCacheKey = 'am_lvl_cache_v7'` (mode-scoped keys for Normal vs World, precomputing upcoming levels asynchronously).
- **Zero-Gap Packing**: `_fillAllGapsZeroEmpty` (tail extension, blocked new `>= 2`-cell arrow, head advance, steal-and-split + `Strategy A/B/C/D` density reducers) paired with `_guaranteedZeroGapMaskFallback` ensures **every cell inside every Normal rectangle or World silhouette is filled (`0` empty gaps)**.
- **Strict Curve Gates & Boss Levels**:
  - Free-arrow density scales progressively across `1..1040`, with 1-in-8 breather levels (`n > 8 && n % 8 == 5 && !isBoss`).
  - Every 10th level (`% 10 == 0`) is a **Boss Level** selecting peak difficulty across up to 5 valid candidates.
  - `LevelAnalysis` computes `difficultyScore` from target dots, arrow count, corner density, average free choices per step, and trap arrows. Verified monotonic progression across all 1,040 levels (`552.66` avg score in Lv1–100 scaling up to `1350.58` in Lv1001–1040).
- **Unlock & Progression Rules**:
  - Category `c` unlocks once **20 of 40 levels (50%)** in Category `c - 1` are cleared (or legacy `unlockedLevel` reaches `c * 40 - 39`).
  - Within an unlocked Category, Stage 1 of every Item is open (`1-1`, `2-1`, ..., `10-1`), while Stages `2..4` unlock sequentially per item.
  - Clearing Stage `4` of any Item triggers `ItemCompletedDialog` with full-color vector art reveal, sparkle animation, and celebration chime.

---

## 3. Screens & Navigation Architecture (`lib/app_router.dart`)

| Route | Screen | Key Capabilities |
|---|---|---|
| `/` | `SplashScreen` | Plain `#FFFFFF` Android cold-start launch (`transparent_splash`), Flutter 3D `"ARROW MASTER"` wordmark (`_SplashLogo3D`), precaches images, initializes storage/levels/audio, animated `LOADING ......` text. |
| `/home` | `HomeScreen` | Centered `HomeArrowEmblem` (white-filled, bold pink-outlined curved `"ARROW MASTER"` banner over purple circle with white rim & edge-to-edge white opposing arrows), Coin/Gem `CurrencyBar`, flush-left `PRIZE` chest tile, flush-right `DAILY` + `ACHIEVEMENTS` tiles, Normal-mode `"LEVEL XX"` pill, green `CONTINUE` CTA, `BottomNavBar`. |
| `/worlds` | `WorldsScreen` | 26 Apple-Today-style Category hero cards (3-item vector collage previews), Hero transition into a 2-column 10-Item grid (grey silhouette -> full color at `4/4`), bottom sheet with 4 `LevelTile` stages routing to `/game/world/:level` (`RESUME` badge when active save exists) + Category Milestone chests (`40`, `80`, `120` stars). |
| `/game` | `GameScreen` | Full-screen dot-grid `PuzzleBoard` (`InteractiveViewer`) across `/game/:level` (Normal rectangular board), `/game/world/:level` (World shape board), and `/game/daily` (Daily Puzzle); HUD (hearts, level/daily title, golden key indicator, coins/gems), Undo/Hint/Rule/Zoom controls, Pause/Restart/Leave/Complete/Fail/Item-Completed dialogs. |
| `/achievements` | `AchievementsScreen` | Full-screen Daily & Weekly sliding tabs (`DAILY` / `WEEKLY` with Monday 00:00 reset, 5 weekly goals, `25`-gem bonus chest) plus bottom `MILESTONES` progression section (`WorldMilestones`). |
| `/shop` | `ShopScreen` | Arrow skins/themes (including **5 Category-exclusive themes** `Fruits Emerald`..`Nature Gold` unlocked via Category `1..5` completion or `90` stars), Power-Up packs, Coin/Gem bundles, Starter Bundle, Remove Ads, and Restore Purchases. |
| `/profile` | `ProfileScreen` | `CustomScrollView` + collapsing `SliverAppBar` with `120px` editable avatar, editable player name (clean `StatefulWidget` dialog lifecycle), `#ID` badge + `CLASSIC` / `WORLDS` level pills, `"LEVELS CLEARED x / 1040"` hero card, 6 animated count-up cards with multi-color 3D game artworks (`LevelFlagArtwork`, `StarArtwork`, `StreakFlameArtwork`, `CoinIcon`, `KeyIcon`, `TrophyMedalArtwork`), `"EQUIPPED ARROW THEME"` + `CHANGE`, Quick Actions (`SETTINGS`, `SHOP`, `WORLDS`). |
| `/daily-rewards` | `DailyRewardsScreen` | 7-day calendar streak rewards (`day_reward_cell.dart`), double-reward ad option, claim modal. |
| `/prize-machine` | `PrizeMachineScreen` | Spend `3` collected golden keys to roll gacha chest rewards (`coins`, `gems`, `hints`, rare themes) via `PrizeClaimedDialog`. |

---

## 4. Storage Persistence Keys (`SharedPreferences`)

- Economy & Meta: `am_coins`, `am_gems`, `am_bonus_hints`, `am_keys`, `am_unlocked_level`, `am_normal_unlocked_level`, `am_last_category_index`, `am_best_scores`, `am_total_coins_earned`, `am_total_keys_collected`, `am_free_gift_next_ms`, `am_prize_round_state`, `am_fail_streaks`
- Packed Progress Bitmasks / Maps: `am_stars_packed`, `am_normal_stars_packed`, `am_level_stars`, `am_completed_levels`, `am_keys_collected_packed`, `am_normal_keys_packed` (once-per-level golden key bitmasks), `am_lvl_cache_v7` (generated board disk cache), `am_saved_board` (mid-level resume JSON)
- Customization & Profile: `am_player_name`, `am_player_id`, `am_avatar_id`, `am_avatar_bg_index`, `am_owned_themes`, `am_equipped_theme`
- Achievements, Milestones & Daily Streaks: `am_daily_achievements`, `am_weekly_achievements`, `am_daily_quests`, `am_achievements`, `am_cat_milestones`, `am_daily_streak`, `am_last_claim_date`, `am_last_challenge_date`
- Audio / Settings / Onboarding / Entitlements: `am_sfx_enabled`, `am_sfx_volume`, `am_music_enabled`, `am_music_volume`, `am_haptics_enabled`, `am_reminders_enabled`, `am_tutorial_done`, `am_remove_ads`, `am_processed_purchases`, `am_analytics_opt_in`, `am_colorblind_mode`, `am_difficulty`, `am_low_perf_mode`, `am_reduce_motion`, `am_reset_zoom_new_level`, `am_show_dot_grid`, `am_show_hint_highlight`, `am_confirm_restart`

---

## 5. Platform, Monetization & Release Foundation (`Phase 6B`)

- **Android Build Configuration** (`android/app/build.gradle.kts`, `gradle-wrapper.properties`, `settings.gradle.kts`):
  - Gradle `9.3.1`, Android Gradle Plugin `9.1.1`, Kotlin `2.3.20`.
  - `compileSdk = 37`, `targetSdk = 36`, `minSdk >= 23`, Java 17 + `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`.
  - `jniLibs.useLegacyPackaging = false` ensuring uncompressed `16 KB`-aligned `.so` segments for Android 15/16+ devices.
  - Conditional release signing (`android/key.properties` with safe debug fallback) and optional Firebase `google-services.json` activation, ProGuard/R8 rules (`android/app/proguard-rules.pro`), Android backup & data extraction XML rules (`backup_rules.xml`, `data_extraction_rules.xml`), and Play Data Safety notes (`docs/DATA_SAFETY.md`).
- **Config Switchboards**:
  - `lib/core/config/ads_config.dart`: switches `MockAdService` vs `AdMobAdService` (`useRealAds = false` by default; interstitial pacing `minLevelForInterstitial = 8`, `levelsPerInterstitial = 3`, `90s` cooldown).
  - `lib/core/config/purchase_config.dart`: switches mock purchases vs `InAppPurchaseService` (`useMockPurchases = true` by default; Play SKU set `am_remove_ads`, `am_starter_bundle`, `am_coins_*`, `am_gems_*`).
  - `lib/core/config/legal_config.dart`: Privacy Policy URL, support email, and Play Store URL placeholders.
- **Notifications & Analytics**:
  - `notification_service.dart` (daily reminders via `flutter_local_notifications`), `analytics_service.dart` / `firebase_analytics_service.dart`, `performance_service.dart`.
- **Responsive Icon Scaling (`lib/core/theme/app_sizes.dart`)**:
  - Anchored to a `390px` reference viewport width via clamped scale factor `[0.90, 1.10]` (`RoundIconButton` `40px`, Game helper buttons `44px`, `CurrencyBar` icons `17px` + `14.5px` numbers, `BottomNavBar` `52px` tiles with `24px` icons and `9.5px` labels, Home shortcut tiles `56px`, hearts `22px`, Profile stat badges `36px`), isolated from system font-size inflation via `MediaQuery.withNoTextScaling`.

---

## 6. Changelog Summary (Phases 3–8)

- **Phase 3–5**: Continuous polyline dot-grid arrows, snake-path `PathMetric` escape animation (`arrowEscapeCellsPerSecond`), slow ease-in curve, blocked head bounce + red flash, `StatefulWidget` dialog lifecycle fixes & safe `CoinFlyOverlay` cleanup.
- **Phase 6A**: First-time interactive tutorial (Lv1–3), immediate mid-level JSON save/resume, daily streak tracking, Shop expansion.
- **Phase 6B**: Android SDK 37 compile / SDK 36 target, AGP `9.1.1` + Gradle `9.3.1`, `16 KB` `.so` packaging, AdMob / IAP / Firebase / Notifications abstractions, backup XML & Data Safety docs.
- **Phase 7A (UI, Cleanup & Key Fix)**:
  - Replaced code emblem on Splash & Home with `assets/images/logo.png` (`BrandLogoImage`) and regenerated launcher icons/native splash.
  - Updated Home 2-column action grid (`PRIZE` left; `DAILY` + `ACHIEVEMENTS` trophy tile stacked right).
  - Upgraded Quests modal into full-screen `/achievements` page (`DAILY` / `WEEKLY` tabs + `MILESTONES`).
  - Removed Share feature (`share_service.dart`, `share_progress_card.dart`, `share_plus`, `path_provider`, UI share buttons), removed `"How to play"` settings button, and consolidated localization to English-only (`app_en.arb`).
  - Redesigned `/profile` into a scrollable `SliverAppBar` showcase with count-up stat badges and `"LEVELS CLEARED x / 1040"` progress card.
  - Enforced once-per-level Golden Key persistence (`am_keys_collected_packed`).
- **Phase 7B (26 Categories × 10 Items × 4 Levels = 1,040 & Zero-Gap Generator)**:
  - Built normalized unit-box `ShapeDSL` (`shape_dsl.dart`) and **260** custom vector items across **26 Categories** (`item_shapes_part1.dart`, `item_shapes_part2.dart`, `world_catalog.dart`).
  - Rebuilt level generator (`level_repository.dart`, `am_lvl_cache_v6`) for **0 empty spaces** (`_fillAllGapsZeroEmpty` + `_guaranteedZeroGapMaskFallback`), steeper difficulty curve, trap-arrow & choice metrics, and peak-difficulty Boss rounds.
  - Updated `WorldsScreen`, `ItemCompletedDialog`, `ShopCatalog` (5 Category-exclusive themes), and `WorldMilestones` (`[40, 80, 120]` across 26 categories).
- **Phase 8 (Level Consistency, Shop Coming Soon, Splash/Home/Profile Redesign, Icon Audit & Prize Machine Fix)**:
  - Added `LevelDisplayInfo` (`level_display_info.dart`) as the single source of truth for `'LEVEL {globalNumber}'`, `'{ItemName} - {tier}/4'`, and `'DAILY PUZZLE'` across Home, Worlds cards/popups, Game HUD, all game dialogs (`Paused`, `Restart`, `Leave`, `Complete`, `Failed`), and Profile.
  - Added `ShopCatalog.realMoneyPurchasesEnabled = false`, placing real-money Shop cards (Coin packs, Gem packs, Starter Bundle, Remove Ads, and Restore Purchases) into a disabled lavender/grey `'COMING SOON'` state with a diagonal `'SOON'` ribbon while keeping Coins/Gems/Free Gift active.
  - Redesigned `SplashScreen` (`#FFFFFF`, `88%`-width `assets/images/logo.png` centered at `36%` height with 300ms fade-in only, animated `'LOADING ......'` at `73%` height) and updated `HomeScreen` to render the custom-painted `HomeArrowEmblem` (purple gradient circle, lighter lavender ring, chunky rounded white opposing arrows, curved pink/white-outlined `'ARROW MASTER'` arc) and 3D shortcut tiles.
  - Fixed `PrizeMachineScreen` & `ChestWidget`: added `HitTestBehavior.opaque` + `SizedBox.expand`, removed blocking stagger wrappers on slots `0..8`, and preserved `_completingRound` snapshot so the 3rd chest (including slot 8 bottom-right) shakes and reveals its reward before remaining chests preview-flip and before `PRIZE CLAIMED!` opens.
  - Introduced `AppSizes` (`app_sizes.dart`) across HUD, CurrencyBar, BottomNavBar, RoundIconButton, Home tiles, Game helpers/hearts, Shop, and Profile; rebuilt `ProfileScreen` using `ScreenScaffold`, cyan ticket banners, purple-bordered white cards, pink folded-tail ribbon nameplate, `LevelTile`-style stat tiles, and 3D quick action tiles.
- **Phase 9 (Android Launch Fix, Figma Home Emblem & Edge Layout, Normal vs World Modes, Rich Profile Artwork & Tutorial Removal)**:
  - Removed the centered Android cold-start app-icon splash graphic (`transparent_splash.xml`, plain `#FFFFFF` `launch_background.xml` & `flutter_native_splash.yaml`) and switched `SplashScreen` back to `_SplashLogo3D` (`"ARROW MASTER"` wordmark + `LOADING ......`).
  - Updated `HomeArrowEmblem` / `_ArchedTitlePainter` to match Figma `18:2` (white-filled, bold pink-outlined arched `"ARROW MASTER"`, white-rimmed purple circle with edge-to-edge opposing white rounded arrows) and aligned `PRIZE` flush left and `DAILY` + `ACHIEVEMENTS` flush right.
  - Separated `GameMode.normal` (classic full-grid rectangular levels launched from Home with independent `am_normal_*` progress) from `GameMode.world` (1,040 vector-silhouette campaign levels launched from Worlds via `/game/world/:level`).
  - Replaced flat white `StatBadgeIcon` glyphs on `ProfileScreen` with multi-color 3D game artworks (`LevelFlagArtwork`, `StarArtwork`, `StreakFlameArtwork`, `CoinIcon`, `KeyIcon`, `TrophyMedalArtwork`).
  - Removed the Levels 1–3 interactive tutorial (`tutorial_overlay.dart`, `am_tutorial_done` gating, Lv2 blocked-tap immunity, and `tutorial*` l10n keys).
