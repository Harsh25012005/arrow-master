import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../services/audio_service.dart';
import '../services/haptic_service.dart';
import '../theme/app_animations.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';

enum NavTab { worlds, home, shop, profile }

/// Single constant name for the first navigation tab so it can be renamed
/// cleanly in one place.
const String kWorldsNavTabLabel = 'WORLDS';

/// Bottom navigation bar matching Figma `49:172`: four 3D colored tiles wrapped
/// in a 3px white rim, with a soft grey outer cushion on inactive tabs and a
/// vibrant color-matched cushion + bounce-up pop on the active tab.
class BottomNavBar extends StatelessWidget {
  const BottomNavBar({
    super.key,
    required this.onTabSelected,
    this.activeTab,
  });

  final ValueChanged<NavTab> onTabSelected;
  final NavTab? activeTab;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.navBarWhite,
        border: Border(
          top: BorderSide(color: AppColors.subtleBorder, width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0F000000),
            offset: Offset(0, -3),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: MediaQuery.withNoTextScaling(
            child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavTile(
                label: context.l10n.navWorlds,
                icon: Icons.public_rounded,
                topColor: AppColors.pinkButtonTop,
                bottomColor: AppColors.pinkButtonBottom,
                selected: activeTab == NavTab.worlds,
                onTap: () => onTabSelected(NavTab.worlds),
              ),
              _NavTile(
                label: context.l10n.navHome,
                icon: Icons.home_rounded,
                topColor: AppColors.cyanTileTop,
                bottomColor: AppColors.cyanTileBottom,
                selected: activeTab == NavTab.home,
                onTap: () => onTabSelected(NavTab.home),
              ),
              _NavTile(
                label: context.l10n.navShop,
                icon: Icons.shopping_bag_rounded,
                topColor: AppColors.goldTileTop,
                bottomColor: AppColors.goldTileBottom,
                selected: activeTab == NavTab.shop,
                onTap: () => onTabSelected(NavTab.shop),
              ),
              _NavTile(
                label: context.l10n.navProfile,
                icon: Icons.person_rounded,
                topColor: AppColors.purpleTileTop,
                bottomColor: AppColors.purpleTileBottom,
                selected: activeTab == NavTab.profile,
                onTap: () => onTabSelected(NavTab.profile),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatefulWidget {
  const _NavTile({
    required this.label,
    required this.icon,
    required this.topColor,
    required this.bottomColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color topColor;
  final Color bottomColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = AppAnimations.reduceMotion(context);
    final tileW = AppSizes.bottomNavTileWidth(context);
    final tileH = AppSizes.bottomNavTileHeight(context);
    final iconSz = AppSizes.bottomNavIcon(context);
    final labelFont = AppSizes.bottomNavLabelFont(context);
    final drop = _pressed ? 3.0 : (widget.selected ? -2.5 : 0.0);
    final scale = _pressed
        ? 0.94
        : (widget.selected ? 1.05 : 1.0);

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticService.instance.light();
        AudioService.instance.playSfx('button_tap');
        widget.onTap();
      },
      child: AnimatedScale(
        scale: reduce ? 1.0 : scale,
        duration: AppAnimations.orZero(context, const Duration(milliseconds: 220)),
        curve: Curves.easeOutBack,
        child: SizedBox(
          width: tileW,
          height: tileH + 4,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedPositioned(
                duration: AppAnimations.orZero(
                  context,
                  const Duration(milliseconds: 200),
                ),
                curve: Curves.easeOutBack,
                left: 0,
                right: 0,
                top: drop,
                height: tileH,
                child: AnimatedContainer(
                  duration: AppAnimations.orZero(
                    context,
                    const Duration(milliseconds: 200),
                  ),
                  decoration: BoxDecoration(
                    color: widget.bottomColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.white, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: widget.selected
                            ? widget.bottomColor
                            : AppColors.navTileShadowGrey,
                        offset: const Offset(0, 3.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: double.infinity,
                      height: tileH - 9,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: widget.topColor,
                        borderRadius: BorderRadius.circular(9.5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(widget.icon, color: AppColors.white, size: iconSz),
                          const SizedBox(height: 1),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.label,
                              style: AppTextStyles.navTileLabel.copyWith(
                                fontSize: labelFont,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
