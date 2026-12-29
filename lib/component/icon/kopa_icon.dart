import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Kopa's own line icons, drawn on a 24 px grid. Generated from the approved
/// redesign, so keep the paths as they are.
enum KopaIcons {
  coin(
    '<circle cx="12" cy="12" r="8.5"/><path d="M14.8 9.2c-.5-1-1.500-1.500-2.800-1.500-1.600 0-2.700.8-2.700 2 0 2.900 5.600 1.500 5.600 4.500 0 1.300-1.200 2.100-2.900 2.100-1.400 0-2.500-.6-3-1.600M12 6v1.700M12 16.300V18"/>',
  ),
  home(
    '<path d="M4 10.5 12 4l8 6.5V19a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 19z"/><path d="M9.5 20.5V15a2.5 2.5 0 0 1 5 0v5.5"/>',
  ),
  matches(
    '<rect x="3" y="5.5" width="18" height="13" rx="2"/><path d="M12 5.5v13M3 9.5h3v5H3M21 9.5h-3v5h3"/><circle cx="12" cy="12" r="2.2"/>',
  ),
  statistics(
    '<rect x="4" y="12" width="4" height="8" rx="1"/><rect x="10" y="8" width="4" height="12" rx="1"/><rect x="16" y="4" width="4" height="16" rx="1"/>',
  ),
  squad(
    '<circle cx="12" cy="8.500" r="3"/><path d="M6.500 19c0-3 2.300-5 5.500-5s5.500 2 5.500 5"/><circle cx="4.800" cy="10.500" r="2"/><circle cx="19.200" cy="10.500" r="2"/><path d="M1.800 17.500c0-1.800 1-3 2.600-3.300M22.200 17.500c0-1.800-1-3-2.600-3.300"/>',
  ),
  chevronRight(
    '<path d="M9 5l7 7-7 7"/>',
  ),
  close(
    '<path d="M6 6l12 12M18 6L6 18"/>',
  ),
  chevronLeft(
    '<path d="M15 5l-7 7 7 7"/>',
  ),
  check(
    '<path d="M5 12.500l4.500 4.500L19 7.500"/>',
  ),
  chevronDown(
    '<path d="M6 9l6 6 6-6"/>',
  ),
  plus(
    '<path d="M12 5v14M5 12h14"/>',
  ),
  ball(
    '<circle cx="12" cy="12" r="8.500"/><path d="M12 8l3.800 2.800-1.500 4.400H9.700l-1.500-4.400z" fill="currentColor"/>',
  ),
  more(
    '<circle cx="5" cy="12" r="2" fill="currentColor" stroke="none"/><circle cx="12" cy="12" r="2" fill="currentColor" stroke="none"/><circle cx="19" cy="12" r="2" fill="currentColor" stroke="none"/>',
  ),
  addPlayer(
    '<circle cx="10" cy="8" r="3.500"/><path d="M3.500 20c0-3.600 2.800-6 6.500-6 1.200 0 2.300.3 3.200.7M18 14v6M15 17h6"/>',
  ),
  swap(
    '<path d="M4 8.500h15M15.500 4.500l4 4M20 15.500H5M8.500 19.500l-4-4"/>',
  ),
  edit(
    '<path d="M4.500 19.500l1-4.200L16.200 4.600a1.900 1.900 0 0 1 2.700 0l.5.5a1.900 1.900 0 0 1 0 2.700L8.700 18.500zM14 6.800l3.200 3.200"/>',
  ),
  minus(
    '<path d="M5 12h14"/>',
  ),
  undo(
    '<path d="M8 5L4 9l4 4"/><path d="M4 9h10a5.500 5.500 0 0 1 0 11h-3"/>',
  ),
  pin(
    '<path d="M12 21s6.500-6 6.500-11a6.500 6.500 0 0 0-13 0c0 5 6.500 11 6.500 11z"/><circle cx="12" cy="10" r="2.300"/>',
  ),
  eye(
    '<path d="M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12z"/><circle cx="12" cy="12" r="2.800"/>',
  ),
  link(
    '<path d="M10 14a4 4 0 0 0 5.700 0l3-3a4 4 0 0 0-5.700-5.700l-1 1M14 10a4 4 0 0 0-5.700 0l-3 3a4 4 0 0 0 5.700 5.700l1-1"/>',
  ),
  list(
    '<path d="M8.500 6.500h11M8.500 12h11M8.500 17.500h11M4.500 6.500h.01M4.500 12h.01M4.500 17.500h.01"/>',
  ),
  calendar(
    '<rect x="3.500" y="5" width="17" height="15.500" rx="2"/><path d="M3.500 10h17M8 3v4M16 3v4"/>',
  ),
  scoreboard(
    '<rect x="3" y="6" width="18" height="12" rx="2"/><path d="M12 6v12M7.500 10v4M16.500 10v4"/>',
  ),
  bell(
    '<path d="M6 16.500V11a6 6 0 0 1 12 0v5.500l1.500 1.500h-15z"/><path d="M10 20.500h4"/>',
  ),
  shirt(
    '<path d="M8.500 4L3 7l2 4.500 2-.8V20h10v-9.300l2 .8L21 7l-5.500-3a3.500 3.500 0 0 1-7 0z"/>',
  ),
  trash(
    '<path d="M5 7h14M10 7V4.500h4V7M7 7l1 12.500h8L17 7M10.500 11v5M13.500 11v5"/>',
  ),
  search(
    '<circle cx="11" cy="11" r="6.500"/><path d="M16 16l4.500 4.500"/>',
  ),
  share(
    '<path d="M12 15V4M8 7.500L12 3.500l4 4M6 11.500H5V20h14v-8.500h-1"/>',
  ),
  globe(
    '<circle cx="12" cy="12" r="8.500"/><path d="M3.500 12h17M12 3.500c5 5 5 12 0 17M12 3.500c-5 5-5 12 0 17"/>',
  ),
  filters(
    '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
  );

  const KopaIcons(this.body);

  /// The shapes inside the icon's `<svg>`.
  final String body;
}

/// Draws one of [KopaIcons]. Decorative unless it gets a [semanticLabel].
class KopaIcon extends StatelessWidget {
  final KopaIcons icon;
  final double size;

  /// Defaults to the surrounding [IconTheme], like Flutter's own `Icon`.
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  const KopaIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final color = this.color ??
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color!;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
      'fill="none" stroke="currentColor" stroke-width="$strokeWidth" '
      'stroke-linecap="round" stroke-linejoin="round">${icon.body}</svg>',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
