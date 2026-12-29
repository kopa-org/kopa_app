import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/button/text_action.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/match_poll_user_votes_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "Kampens spiller" on a played match. Tapping it opens every vote and the
/// way to change them. Without a [poll] it offers to hold one.
class MatchPollDetailsCard extends StatefulWidget {
  final MatchPollDetails? poll;
  final VoidCallback? onEdit;
  final VoidCallback? onCreate;

  const MatchPollDetailsCard({
    super.key,
    required this.poll,
    this.onEdit,
    this.onCreate,
  });

  @override
  State<MatchPollDetailsCard> createState() => _MatchPollDetailsCardState();
}

class _MatchPollDetailsCardState extends State<MatchPollDetailsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final poll = widget.poll;
    final l10n = AppLocalizations.of(context)!;
    final canExpand = poll != null &&
        (poll.matchPollUserVotesDetails.isNotEmpty || widget.onEdit != null);

    return Semantics(
      button: canExpand,
      expanded: canExpand ? _expanded : null,
      onTapHint: canExpand
          ? (_expanded ? l10n.matchPollHideVotes : l10n.matchPollShowAllVotes)
          : null,
      child: KopaCard(
        key: const ValueKey('match-poll-card'),
        borderRadius: 20,
        onTap: canExpand ? () => setState(() => _expanded = !_expanded) : null,
        child: AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(l10n, poll),
              if (_expanded && poll != null) ..._votes(l10n, poll),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary(AppLocalizations l10n, MatchPollDetails? poll) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final secondary = styles.body3.copyWith(color: colors.textSecondary);
    // Large text needs the room more than the drawing does.
    final showsDrawing = MediaQuery.textScalerOf(context).scale(1) <= 1.3;

    return Row(
      children: [
        if (poll != null) ...[
          ExcludeSemantics(child: _circles(poll)),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.matchPollTitle, style: secondary),
              Text(
                poll?.winnerName ?? l10n.uiNotSelectedYet,
                key: const ValueKey('match-poll-winner'),
                style: styles.sectionHeader.copyWith(height: 1.15),
              ),
              if (poll != null)
                if (_voteLine(l10n, poll) case final line?)
                  Text(line, style: secondary.copyWith(height: 1.5)),
              if (poll == null)
                if (widget.onCreate case final onCreate?)
                  TextAction(
                    key: const ValueKey('match-poll-create'),
                    text: l10n.matchPollCreateAction,
                    padding: EdgeInsets.zero,
                    onPressed: onCreate,
                  ),
            ],
          ),
        ),
        if (showsDrawing) ...[
          const SizedBox(width: 14),
          SvgPicture.asset(
            'assets/illustrations/kopa_stat_votes.svg',
            height: 84,
            excludeFromSemantics: true,
          ),
        ],
      ],
    );
  }

  /// The winner, or the first two when it is a tie.
  Widget _circles(MatchPollDetails poll) {
    String? positionOf(MatchPollUserVotesDetails vote) =>
        vote.userId != null && vote.userId == poll.playerOfTheMatchDetails?.id
            ? poll.playerOfTheMatchDetails?.position
            : null;
    final tied = poll.winningVotes;
    if (tied.length > 1) {
      return PlayerStack(
        size: 48,
        overlap: 16,
        max: 1,
        players: [
          for (final vote in tied)
            (name: _nameOf(vote), position: positionOf(vote)),
        ],
      );
    }
    return PlayerCircle.forName(
      poll.winnerName,
      position: poll.playerOfTheMatchDetails?.position,
      size: 64,
    );
  }

  /// "4 af 7 stemmer"; null for an older poll that only holds the winner.
  String? _voteLine(AppLocalizations l10n, MatchPollDetails poll) {
    final votes = poll.matchPollUserVotesDetails;
    if (votes.isEmpty) {
      return poll.playerOfTheMatchVotes > 0
          ? l10n.matchPollVoteCount(poll.playerOfTheMatchVotes)
          : null;
    }
    final total = votes.fold(0, (sum, vote) => sum + vote.numberOfVotes);
    final most = votes.fold(
        0, (top, vote) => vote.numberOfVotes > top ? vote.numberOfVotes : top);
    return l10n.matchVotesOf(most, total);
  }

  String _nameOf(MatchPollUserVotesDetails vote) =>
      vote.userName ??
      vote.externalPlayerName ??
      AppLocalizations.of(context)!.matchPollUnknownPlayer;

  List<Widget> _votes(AppLocalizations l10n, MatchPollDetails poll) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final votes = [...poll.matchPollUserVotesDetails]
      ..sort((a, b) => b.numberOfVotes.compareTo(a.numberOfVotes));

    return [
      const SizedBox(height: 12),
      for (final vote in votes)
        DecoratedBox(
          key: ValueKey(
              'match-poll-vote-${vote.userId ?? -vote.externalPlayerId!}'),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.background)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    _nameOf(vote),
                    style: styles.bodyBold.copyWith(letterSpacing: 0),
                  ),
                ),
                Text(
                  l10n.matchPollVoteCount(vote.numberOfVotes),
                  style: styles.body3.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      if (widget.onEdit case final onEdit?)
        Align(
          alignment: Alignment.centerLeft,
          child: TextAction(
            key: const ValueKey('match-poll-edit'),
            text: l10n.matchPollEdit,
            padding: EdgeInsets.zero,
            onPressed: onEdit,
          ),
        ),
    ];
  }
}
