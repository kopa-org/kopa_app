import 'package:flutter/material.dart';
import 'package:kopa/component/home/home_countdown.dart';
import 'package:kopa/component/match/match_face_off.dart';
import 'package:kopa/component/match/match_facts.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/helpers/match_place.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:url_launcher/url_launcher.dart';

/// The event everybody opens Kopa for: how long until it starts, who plays,
/// when to meet and where. Green for a match, blue for training.
class HomeEventCard extends StatelessWidget {
  final MatchDetails event;
  final TeamDetails? ownTeam;
  final VoidCallback onOpen;

  const HomeEventCard({
    super.key,
    required this.event,
    required this.ownTeam,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final animate = !MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(Spacing.borderRadiusExtraLarge);
    // On the smallest phones the answer below must not end under the tab bar.
    final compact = MediaQuery.sizeOf(context).height < 700;
    final middle = compact ? 104.0 : 140.0;
    final what = event.isTraining
        ? l10n.eventTraining
        : l10n.matchVersus(event.homeTeam ?? '?', event.awayTeam ?? '?');

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: AnimatedContainer(
        key: const ValueKey('home-event-card'),
        duration: animate ? const Duration(milliseconds: 400) : Duration.zero,
        decoration: BoxDecoration(
          color:
              event.isTraining ? colors.trainingSurface : colors.matchSurface,
          borderRadius: radius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              // Under the content, so the place keeps its own tap.
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: l10n.homeOpenEvent(
                    what,
                    DateHelper.getFormattedMatchDate(event.date),
                  ),
                  child: InkWell(
                    key: const ValueKey('home-open-event'),
                    onTap: onOpen,
                    borderRadius: radius,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IgnorePointer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          constraints:
                              BoxConstraints(minHeight: compact ? 64 : 76),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 14, 20, 0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              heightFactor: 1,
                              child: HomeCountdown(target: event.date),
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(minHeight: middle),
                          child: AnimatedSwitcher(
                            duration: animate
                                ? const Duration(milliseconds: 400)
                                : Duration.zero,
                            layoutBuilder: (current, _) =>
                                current ?? const SizedBox.shrink(),
                            child: KeyedSubtree(
                              key: ValueKey(event.id),
                              child: event.isTraining
                                  ? _training(context, l10n, middle)
                                  : Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          12, compact ? 4 : 14, 12, 8),
                                      child: MatchFaceOff(
                                        match: event,
                                        ownTeam: ownTeam,
                                        badgeSize: compact ? 56 : 70,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 84),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
                      child: Align(
                        heightFactor: 1,
                        child: MatchFacts(
                          match: event,
                          onOpenMap: () => launchUrl(
                            mapsUriFor(event.location),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _training(
    BuildContext context,
    AppLocalizations l10n,
    double height,
  ) {
    final category = event.category?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 0, 20, 0),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                l10n.eventTraining,
                maxLines: 1,
                style: sizedText(context, 54, FontWeight.w800,
                    height: 1.05, spacing: -2),
              ),
            ),
            if (category.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 4),
                child: Text(
                  category,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: sizedText(context, 16, FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
