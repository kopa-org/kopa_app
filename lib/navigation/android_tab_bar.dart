import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/theme/app_colors.dart';

/// The floating main tab bar on Android: icons only, with a dark pill behind
/// the selected one. iOS uses the glass bar with the same icons.
class AndroidTabBar extends StatelessWidget {
  final List<({KopaIcons icon, String label})> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const AndroidTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // Content fades out around the bar and behind the system gesture area.
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.background.withValues(alpha: 0), colors.background],
          stops: const [0, .6],
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              // Solid, so content scrolling behind never mixes with the icons.
              color: colors.surface,
              shape: const StadiumBorder(),
              shadows: [
                BoxShadow(
                  color: colors.floatingShadow,
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: MergeSemantics(
                          child: Semantics(
                            label: tabs[i].label,
                            button: true,
                            selected: i == selectedIndex,
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => onTabSelected(i),
                              child: AnimatedContainer(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 250),
                                curve: Curves.easeOutCubic,
                                height: 56,
                                alignment: Alignment.center,
                                decoration: ShapeDecoration(
                                  color: i == selectedIndex
                                      ? colors.dirt
                                      : colors.dirt.withValues(alpha: 0),
                                  shape: const StadiumBorder(),
                                ),
                                child: KopaIcon(
                                  tabs[i].icon,
                                  size: 26,
                                  color: i == selectedIndex
                                      ? colors.white
                                      : colors.textSecondary,
                                ),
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
        ),
      ),
    );
  }
}
