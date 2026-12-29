import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';

/// "Sejr", "Uafgjort" or "Tabt", seen from the team's side.
class MatchOutcomeText extends StatelessWidget {
  final MatchDetails match;
  final String? ownTeam;

  const MatchOutcomeText({super.key, required this.match, this.ownTeam});

  @override
  Widget build(BuildContext context) {
    final scores = match.scoresFor(ownTeam);
    if (scores == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final (text, color) = switch (scores.own.compareTo(scores.opponent)) {
      > 0 => (l10n.uiWin, colors.successForeground),
      < 0 => (l10n.uiLoss, colors.errorForeground),
      _ => (l10n.uiDraw, colors.textSecondary),
    };
    return Text(
      text,
      style: sizedText(context, 14, FontWeight.w700, height: 1.4, color: color),
    );
  }
}
