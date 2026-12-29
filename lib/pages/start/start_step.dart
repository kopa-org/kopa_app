/// The screens of the start flow, from the first launch to the team.
///
/// They share one stage: your own shirt moves from screen to screen while
/// the rail with the team's shirts comes and goes.
enum StartStep {
  welcome(left: 115, top: 160, scale: .8, content: 372, rail: true),
  invited(left: 115, top: 160, scale: .8, content: 372, rail: true),
  login(left: 115, top: 136, scale: .8, content: 318, rail: true),
  name(left: 95, top: 124, scale: 1, content: 330),
  account(left: 120, top: 116, scale: .75, content: 290),
  choose(left: 120, top: 116, scale: .75, content: 290),
  search(left: 276, top: 116, scale: .47, content: 124, docked: true),
  position(left: 276, top: 116, scale: .47, content: 124, docked: true),
  team(left: 95, top: 124, scale: 1, content: 330),
  logo(left: 75, top: 116, scale: 1.2, content: 360),
  waiting(left: 115, top: 160, scale: .8, content: 372, rail: true),
  joined(left: 115, top: 160, scale: .8, content: 372, rail: true),
  share(left: 115, top: 160, scale: .8, content: 372, rail: true);

  const StartStep({
    required this.left,
    required this.top,
    required this.scale,
    required this.content,
    this.rail = false,
    this.docked = false,
  });

  /// Where the 200 wide shirt is, on the design's 390 wide page.
  final double left;
  final double top;
  final double scale;

  /// Where the title starts.
  final double content;

  /// The shirt hangs on the rail between two others.
  final bool rail;

  /// The shirt sits small in the corner, next to the title.
  final bool docked;

  /// Kopa's logo instead of the back button.
  bool get showsLogo => rail && this != login;
}
