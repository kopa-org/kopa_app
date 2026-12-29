import 'package:flutter/material.dart';
import 'package:kopa/component/button/text_action.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/match/match_events_timeline.dart';
import 'package:kopa/component/match/match_page_scaffold.dart';
import 'package:kopa/component/match/match_poll_details_card.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A played match: the result, the player of the match, what happened and
/// who was there.
class PostMatchDetailsPage extends StatelessWidget {
  final MatchDetails match;
  final UserDetails user;
  final Widget? headerAction;
  final Future<void> Function()? onRefresh;
  final VoidCallback onAddEvent;
  final VoidCallback? onCreateMatchPoll;
  final VoidCallback? onEditMatchPoll;
  final ValueChanged<int>? onDeleteEvent;
  final Future<void> Function(List<int>)? onReorderEvents;
  final Widget? bottomNavigationBar;
  final Widget? tasksSection;

  /// Adds a loan player who also played; no button without it.
  final VoidCallback? onAddExternalPlayer;

  const PostMatchDetailsPage({
    super.key,
    required this.match,
    required this.user,
    this.headerAction,
    required this.onAddEvent,
    this.onCreateMatchPoll,
    this.onEditMatchPoll,
    this.onDeleteEvent,
    this.onReorderEvents,
    this.onRefresh,
    this.bottomNavigationBar,
    this.tasksSection,
    this.onAddExternalPlayer,
  });

  @override
  Widget build(BuildContext context) {
    final score = '${match.homeTeamScore ?? '-'}–${match.awayTeamScore ?? '-'}';
    return MatchPageScaffold(
      match: match,
      ownTeam: user.teamDetails,
      showFacts: false,
      center: _Score(score, size: 64),
      collapsedCenter: _Score(score, size: 24),
      headerAction: headerAction,
      onRefresh: onRefresh ?? () async {},
      bottomNavigationBar: bottomNavigationBar,
      children: [
        MatchPollDetailsCard(
          poll: match.matchPollDetails,
          onCreate: onCreateMatchPoll,
          onEdit: onEditMatchPoll,
        ),
        MatchEventsTimeline(
          events: match.matchEventDetailsList ?? const [],
          canAddEvent: true,
          canReorderEvents: onReorderEvents != null,
          onAddEvent: onAddEvent,
          onDeleteEvent: onDeleteEvent,
          onReorderEvents: onReorderEvents,
          opponentName: match.opponentName(user.teamDetails?.title),
        ),
        _Team(match: match, onAddExternalPlayer: onAddExternalPlayer),
        if (tasksSection != null) tasksSection!,
      ],
    );
  }
}

class _Score extends StatelessWidget {
  final String text;
  final double size;

  const _Score(this.text, {required this.size});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: styles.h2.copyWith(fontWeight: FontWeight.w800).copyWith(
          fontSize: size,
          height: 1,
          letterSpacing: .03 * size,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// "Holdet": everybody who played.
class _Team extends StatelessWidget {
  final MatchDetails match;
  final VoidCallback? onAddExternalPlayer;

  const _Team({required this.match, required this.onAddExternalPlayer});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final players = playersByLine(matchParticipants(match));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        SectionHeader(
          title: l10n.matchTeamTitle,
          trailing: onAddExternalPlayer == null
              ? null
              : TextAction(
                  key: const ValueKey('match-add-external-player'),
                  text: l10n.externalPlayerTitle,
                  padding: EdgeInsets.zero,
                  onPressed: onAddExternalPlayer!,
                ),
        ),
        KopaCard(
          borderRadius: 20,
          padding: players.isEmpty
              ? const EdgeInsets.all(16)
              : const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: players.isEmpty
              ? Text(l10n.matchTeamEmpty, style: styles.body3)
              : PlayerGrid(
                  players: [
                    for (final player in players)
                      PlayerGridItem(
                        name: player.name,
                        position: player.position,
                        label: shortNameOf(player, players),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
