import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/helpers/match_place.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// When to meet, when it starts and where: the facts everybody looks for.
/// The place opens the map.
class MatchFacts extends StatelessWidget {
  final MatchDetails match;
  final VoidCallback? onOpenMap;

  /// Size of the times.
  final double valueSize;

  /// The same space between all of them, instead of the times together and
  /// the place on its own.
  final bool isSpread;

  const MatchFacts({
    super.key,
    required this.match,
    this.onOpenMap,
    this.valueSize = 24,
    this.isSpread = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final labelStyle = styles.bodyBold.copyWith(
      fontSize: 14,
      height: 1.2,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
      color: colors.dirt,
    );
    final valueStyle = styles.h2.copyWith(
      fontSize: valueSize,
      height: 1.05,
      letterSpacing: -.032 * valueSize,
      fontWeight: FontWeight.w800,
      color: colors.dirt,
    );
    final place = MatchPlace.of(match.location);

    Widget time(String label, DateTime at) => MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              Text(label, maxLines: 1, style: labelStyle),
              Text(DateHelper.getFormattedTime(at),
                  maxLines: 1, style: valueStyle),
            ],
          ),
        );

    final pitch = place.pitch;
    // With large text the place needs a line of its own.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final times = [
      if (match.meetingTime case final meetingTime?) ...[
        time(l10n.matchFactMeet, meetingTime),
        SizedBox(width: isSpread ? 12 : valueSize * .8),
      ],
      time(
        match.isTraining ? l10n.matchFactTrainingStart : l10n.matchFactKickOff,
        match.date,
      ),
    ];
    final where = match.location.trim().isEmpty
        ? null
        : Semantics(
            button: onOpenMap != null,
            label: l10n.matchFactOpenMap(match.location),
            onTap: onOpenMap,
            excludeSemantics: true,
            child: Material(
              color: colors.surface.withValues(alpha: .42),
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onOpenMap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 3,
                        children: [
                          KopaIcon(KopaIcons.pin, size: 16, color: colors.dirt),
                          Flexible(
                            child: Text(
                              pitch == null
                                  ? l10n.matchFactPlace
                                  : place.ground,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: labelStyle,
                            ),
                          ),
                        ],
                      ),
                      // A name is longer than "Bane 3": smaller letters,
                      // same height.
                      SizedBox(
                        height: MediaQuery.textScalerOf(context)
                            .scale(valueSize * 1.05),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: 1,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              pitch ?? place.ground,
                              maxLines: 1,
                              style: pitch == null
                                  ? valueStyle.copyWith(
                                      fontSize: 18,
                                      letterSpacing: -.4,
                                    )
                                  : valueStyle,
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

    if (stacked) {
      return SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            FittedBox(fit: BoxFit.scaleDown, child: Row(children: times)),
            if (where != null) where,
          ],
        ),
      );
    }
    return Row(
      mainAxisAlignment:
          isSpread ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
      children: [
        ...times,
        const SizedBox(width: 12),
        if (where != null)
          Flexible(
            fit: isSpread ? FlexFit.loose : FlexFit.tight,
            child: Align(
              alignment: Alignment.centerRight,
              widthFactor: isSpread ? 1 : null,
              child: where,
            ),
          ),
      ],
    );
  }
}
