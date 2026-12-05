import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import 'currency_bar.dart';

/// Standard SafeArea screen layout with top-left icon button, optional center
/// header (e.g. hearts in Game), 3-row top-right [CurrencyBar] (Coins, Gems,
/// Keys), and optional bottom navigation bar.
class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({
    super.key,
    required this.body,
    this.leftButton,
    this.centerHeader,
    this.bottomNavigationBar,
    this.coinIconKey,
    this.gemIconKey,
    this.keyIconKey,
    this.backgroundColor = AppColors.background,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 20),
    this.edgeToEdgeBody = false,
  });

  final Widget body;
  final Widget? leftButton;
  final Widget? centerHeader;
  final Widget? bottomNavigationBar;
  final GlobalKey? coinIconKey;
  final GlobalKey? gemIconKey;
  final GlobalKey? keyIconKey;
  final Color backgroundColor;
  final EdgeInsetsGeometry contentPadding;
  final bool edgeToEdgeBody;

  @override
  Widget build(BuildContext context) {
    final header = Padding(
      padding: edgeToEdgeBody ? contentPadding : EdgeInsets.zero,
      child: Column(
        children: [
          const SizedBox(height: 10),
          SizedBox(
            height: AppSizes.headerHeight(context),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    leftButton ??
                        SizedBox(
                          width: AppSizes.roundButton(context),
                          height: AppSizes.roundButton(context),
                        ),
                    CurrencyBar(
                      coinIconKey: coinIconKey,
                      gemIconKey: gemIconKey,
                      keyIconKey: keyIconKey,
                    ),
                  ],
                ),
                if (centerHeader != null) Center(child: centerHeader!),
              ],
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: backgroundColor,
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        bottom: bottomNavigationBar == null,
        child: Padding(
          padding: edgeToEdgeBody ? EdgeInsets.zero : contentPadding,
          child: Column(
            children: [
              header,
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}
