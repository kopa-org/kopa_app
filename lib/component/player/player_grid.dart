import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// One player in a [PlayerGrid].
class PlayerGridItem {
  final String name;
  final String? position;

  /// Under the circle; defaults to the first name. Use it for "Dig".
  final String? label;

  /// A ring around the circle.
  final bool selected;

  /// A small count on the circle, such as goals or votes.
  final int? badge;

  /// Faded and not tappable, e.g. the scorer when picking who assisted.
  final bool enabled;
  final VoidCallback? onTap;
  final Key? key;

  const PlayerGridItem({
    required this.name,
    this.position,
    this.label,
    this.selected = false,
    this.badge,
    this.enabled = true,
    this.onTap,
    this.key,
  });
}

/// Players as coloured circles with their first name, in rows.
class PlayerGrid extends StatelessWidget {
  final List<PlayerGridItem> players;
  final int columns;
  final double circleSize;

  /// A tick on the chosen ones, for picking several.
  final bool showCheck;

  /// The big version that is tapped straight on the page: 68 px circles with
  /// a white edge, a clearer ring and a bigger count.
  final bool large;

  const PlayerGrid({
    super.key,
    required this.players,
    this.columns = 5,
    this.circleSize = 52,
    this.showCheck = false,
  }) : large = false;

  const PlayerGrid.large({super.key, required this.players})
      : columns = 4,
        circleSize = 62,
        showCheck = false,
        large = true;

  @override
  Widget build(BuildContext context) {
    // Large text needs wider cells, or every name is cut.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final columns = scale > 1.5 ? (this.columns - 2).clamp(2, 9) : this.columns;

    return Column(
      spacing: large ? 16 : 12,
      children: [
        for (var row = 0; row < players.length; row += columns)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = row; i < row + columns; i++)
                Expanded(
                  child: i < players.length
                      ? _Cell(
                          key: players[i].key,
                          player: players[i],
                          size: circleSize,
                          showCheck: showCheck,
                          large: large,
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  final PlayerGridItem player;
  final double size;
  final bool showCheck;
  final bool large;

  const _Cell({
    super.key,
    required this.player,
    required this.size,
    required this.showCheck,
    required this.large,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final badge = player.badge;
    final label = player.label ?? firstNameOf(player.name);
    final tappable = player.onTap != null && player.enabled;

    final cell = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Bump(
          count: large ? badge ?? 0 : 0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: EdgeInsets.all(large ? 3 : 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: large ? colors.surface : null,
                  border: Border.all(
                    color:
                        player.selected ? colors.dirt : AppColors.transparent,
                    width: large ? 4 : 2.5,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  ),
                ),
                child: PlayerCircle.forName(
                  player.name,
                  position: player.position,
                  size: size,
                ),
              ),
              if (badge != null || (showCheck && player.selected))
                Positioned(
                  right: large ? -8 : -5,
                  top: large ? -4 : -5,
                  child: Container(
                    height: large ? 28 : 24,
                    constraints: BoxConstraints(minWidth: large ? 28 : 24),
                    padding:
                        EdgeInsets.symmetric(horizontal: badge == null ? 0 : 6),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: colors.dirt,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: large ? colors.background : colors.surface,
                          width: 2,
                        ),
                      ),
                    ),
                    child: badge == null
                        ? KopaIcon(
                            KopaIcons.check,
                            size: 12,
                            strokeWidth: 3.5,
                            color: colors.white,
                          )
                        : Text(
                            '$badge',
                            textScaler: TextScaler.noScaling,
                            style: styles.bodyBold.copyWith(
                              fontSize: large ? 14 : 12,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                              color: colors.white,
                            ),
                          ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: large ? 6 : 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: styles.body.copyWith(
            fontSize: 14,
            height: 1.1,
            letterSpacing: 0,
            fontWeight: large
                ? FontWeight.w600
                : player.selected
                    ? FontWeight.w700
                    : FontWeight.w500,
            color: colors.dirt,
          ),
        ),
      ],
    );

    return Semantics(
      button: player.onTap != null,
      enabled: player.onTap == null ? null : player.enabled,
      selected: player.onTap == null ? null : player.selected,
      label: badge == null ? player.name : '${player.name}, $badge',
      onTap: tappable ? player.onTap : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tappable ? player.onTap : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: player.enabled ? 1 : .4,
          child: cell,
        ),
      ),
    );
  }
}

/// A small jump each time [count] goes up, so a tap is felt.
class _Bump extends StatefulWidget {
  final int count;
  final Widget child;

  const _Bump({required this.count, required this.child});

  @override
  State<_Bump> createState() => _BumpState();
}

class _BumpState extends State<_Bump> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    value: 1,
  );
  late final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.14), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.14, end: 1.0), weight: 60),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void didUpdateWidget(_Bump oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count > oldWidget.count &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}

String firstNameOf(String name) => name.trim().split(RegExp(r'\s+')).first;
