import 'package:flutter/material.dart';
import 'package:kopa/component/home/home_bento_card.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// Asks for the result of a played match while the season is still running
/// and the home hero has moved on to the next match. Once nothing is left on
/// the schedule, `MissingResultHero` takes over.
class MissingResultCard extends StatelessWidget {
  /// The most recent match without a result.
  final MatchDetails match;

  /// How many other played matches also miss a result.
  final int otherMissing;
  final VoidCallback onEnterResult;

  const MissingResultCard({
    super.key,
    required this.match,
    required this.otherMissing,
    required this.onEnterResult,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final home = match.homeTeam ?? l10n.matchScoreHome;
    final away = match.awayTeam ?? l10n.matchScoreAway;
    final radius = BorderRadius.circular(HomeBentoCard.cardRadius);

    return Material(
      color: colors.sunset.withValues(alpha: 0.16),
      borderRadius: radius,
      child: InkWell(
        key: const ValueKey('home-missing-result'),
        borderRadius: radius,
        onTap: onEnterResult,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.scoreboard_outlined,
                  color: colors.dirt,
                  size: 22,
                ),
              ),
              const SizedBox(width: Spacing.itemGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.matchResultReminderTitle,
                      style: textStyles.subtitle2.copyWith(
                        color: colors.dirt,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$home – $away · '
                      '${DateHelper.getFormattedShortWeekdayDate(match.date)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.caption.copyWith(
                        color: colors.dirt,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (otherMissing > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        l10n.wrappedMissingResultMore(otherMissing),
                        style: textStyles.caption3.copyWith(
                          color: colors.dirt,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Icon(Icons.chevron_right_rounded, color: colors.dirt),
            ],
          ),
        ),
      ),
    );
  }
}
