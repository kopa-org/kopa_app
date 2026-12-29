import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Picks the colour, shape and pattern of a team's badge. The badge itself is
/// shown on a shirt above, see `TeamShirt`.
class TeamLogoDesignEditor extends StatelessWidget {
  final TeamLogoDesign design;
  final ValueChanged<TeamLogoDesign> onChanged;
  final String keyPrefix;

  const TeamLogoDesignEditor({
    super.key,
    required this.design,
    required this.onChanged,
    this.keyPrefix = 'team-logo',
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final palette = colors.teamLogoPalette;
    final names = [
      l10n.teamColorGreen,
      l10n.teamColorBlue,
      l10n.teamColorRed,
      l10n.teamColorOrange,
      l10n.teamColorYellow,
      l10n.teamColorBlack,
    ];
    final colorChoices = [
      // A team may have a colour from an earlier palette. Keep it on offer.
      if (!palette.contains(design.color))
        (design.color, l10n.teamColorCurrent),
      for (final (index, color) in palette.indexed) (color, names[index]),
    ];
    String shapeName(TeamLogoShape shape) => switch (shape) {
          TeamLogoShape.circle => l10n.teamShapeCircle,
          TeamLogoShape.square => l10n.teamShapeSquare,
          TeamLogoShape.shield => l10n.teamShapeShield,
          TeamLogoShape.rounded => l10n.teamShapeRounded,
        };
    String patternName(TeamLogoPattern pattern) => switch (pattern) {
          TeamLogoPattern.solid => l10n.teamPatternSolid,
          TeamLogoPattern.verticalSplit => l10n.teamPatternVertical,
          TeamLogoPattern.horizontalSplit => l10n.teamPatternHorizontal,
          TeamLogoPattern.gradient => l10n.teamPatternGradient,
        };
    void update({
      Color? color,
      TeamLogoShape? shape,
      TeamLogoPattern? pattern,
    }) =>
        onChanged(TeamLogoDesign(
          color: color ?? design.color,
          shape: shape ?? design.shape,
          pattern: pattern ?? design.pattern,
        ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: l10n.teamLogoBackgroundColor,
          explicitChildNodes: true,
          child: Row(
            children: [
              for (final (color, name) in colorChoices)
                Expanded(
                  child: Center(
                    child: _Choice(
                      key: ValueKey(
                        '$keyPrefix-color-${TeamLogoDesign.colorToHex(color)}',
                      ),
                      label: name,
                      selected: color == design.color,
                      onTap: () => update(color: color),
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: _Swatch(
                            color: color,
                            selected: color == design.color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          container: true,
          label: l10n.teamLogoShape,
          explicitChildNodes: true,
          child: Row(
            spacing: 8,
            children: [
              for (final shape in TeamLogoShape.values)
                Expanded(
                  child: _Choice(
                    key: ValueKey('$keyPrefix-shape-${shape.name}'),
                    label: shapeName(shape),
                    selected: shape == design.shape,
                    onTap: () => update(shape: shape),
                    child: _Tile(
                      height: 64,
                      radius: 16,
                      selected: shape == design.shape,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: ShapeDecoration(
                          color: design.color,
                          shape: TeamLogoShapeBorder(shape),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          container: true,
          label: l10n.teamLogoPattern,
          explicitChildNodes: true,
          child: Row(
            spacing: 8,
            children: [
              for (final pattern in TeamLogoPattern.values)
                Expanded(
                  child: _Choice(
                    key: ValueKey('$keyPrefix-pattern-${pattern.name}'),
                    label: patternName(pattern),
                    selected: pattern == design.pattern,
                    onTap: () => update(pattern: pattern),
                    child: _Tile(
                      height: 48,
                      radius: 24,
                      selected: pattern == design.pattern,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            patternName(pattern),
                            style: styles.bodyBold.copyWith(
                              fontSize: 14,
                              letterSpacing: 0,
                              color: colors.dirt,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  const _Choice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: child,
        ),
      );
}

class _Swatch extends StatelessWidget {
  final Color color;
  final bool selected;

  const _Swatch({required this.color, required this.selected});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          if (selected) ...[
            BoxShadow(color: colors.dirt, spreadRadius: 6),
            BoxShadow(color: colors.background, spreadRadius: 3),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final double height;
  final double radius;
  final bool selected;
  final Widget child;

  const _Tile({
    required this.height,
    required this.radius,
    required this.selected,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
      foregroundDecoration: selected
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: colors.dirt, width: 3),
            )
          : null,
      child: child,
    );
  }
}
