import 'package:kopa/l10n/current_l10n.dart';
import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

enum MatchResultStatus {
  win,
  draw,
  loss;

  static MatchResultStatus fromScores({
    required int teamScore,
    required int opponentScore,
  }) {
    if (teamScore == opponentScore) return MatchResultStatus.draw;
    return teamScore > opponentScore
        ? MatchResultStatus.win
        : MatchResultStatus.loss;
  }

  /// Maps the API's form values (1 win, 0 draw, -1 loss).
  static MatchResultStatus fromForm(int value) {
    if (value > 0) return MatchResultStatus.win;
    if (value == 0) return MatchResultStatus.draw;
    return MatchResultStatus.loss;
  }

  String get label => switch (this) {
        MatchResultStatus.win => currentL10n.uiWin,
        MatchResultStatus.draw => currentL10n.uiDraw,
        MatchResultStatus.loss => currentL10n.uiLoss,
      };

  /// One-letter form of [label], such as "V" / "U" / "T" in Danish.
  String get letter => switch (this) {
        MatchResultStatus.win => currentL10n.resultLetterWin,
        MatchResultStatus.draw => currentL10n.resultLetterDraw,
        MatchResultStatus.loss => currentL10n.resultLetterLoss,
      };

  /// Fill, and text on top.
  (Color, Color) colors(AppColors colors) => switch (this) {
        MatchResultStatus.win => (colors.grass, colors.white),
        MatchResultStatus.draw => (colors.sunset, colors.dirt),
        MatchResultStatus.loss => (colors.errorForeground, colors.white),
      };
}

/// Filled circle with the result's letter, e.g. a green "V" for a win.
/// Screen readers announce the full word.
class ResultLetterBadge extends StatelessWidget {
  final MatchResultStatus result;
  final double size;

  const ResultLetterBadge({
    required this.result,
    this.size = 24,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final (background, foreground) = result.colors(appColors);

    return Semantics(
      container: true,
      label: result.label,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Text(
          result.letter,
          // The circle does not grow with the text size, so its text cannot.
          textScaler: TextScaler.noScaling,
          style: appTextStyles.bodyBold.copyWith(
            color: foreground,
            fontSize: size * .25 + 6.5,
            letterSpacing: 0,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
      ),
    );
  }
}

enum MatchOverviewChipStatus { success, warning, error, info, neutral }

class MatchOverviewChip extends StatelessWidget {
  final String label;
  final MatchOverviewChipStatus status;
  final IconData? icon;

  const MatchOverviewChip({
    super.key,
    required this.label,
    this.status = MatchOverviewChipStatus.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final (foregroundColor, backgroundColor) = switch (status) {
      MatchOverviewChipStatus.success => (
          appColors.successForeground,
          appColors.successSurface,
        ),
      MatchOverviewChipStatus.warning => (
          appColors.warningForeground,
          appColors.warningSurface,
        ),
      MatchOverviewChipStatus.error => (
          appColors.errorForeground,
          appColors.errorSurface,
        ),
      MatchOverviewChipStatus.info => (
          appColors.infoForeground,
          appColors.infoSurface,
        ),
      MatchOverviewChipStatus.neutral => (appColors.dirt, appColors.offWhite),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 10,
              color: foregroundColor,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: appTextStyles.buttonTiny.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class MatchResultBadge extends StatelessWidget {
  final MatchResultStatus result;

  const MatchResultBadge({required this.result, super.key});

  @override
  Widget build(BuildContext context) {
    final status = switch (result) {
      MatchResultStatus.win => MatchOverviewChipStatus.success,
      MatchResultStatus.draw => MatchOverviewChipStatus.neutral,
      MatchResultStatus.loss => MatchOverviewChipStatus.error,
    };

    return MatchOverviewChip(
      label: result.label,
      status: status,
    );
  }
}
