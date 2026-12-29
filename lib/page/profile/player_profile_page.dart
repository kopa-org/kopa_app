import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/match/team_rows.dart';
import 'package:kopa/component/motion/rise.dart';
import 'package:kopa/component/team/team_role_button.dart';
import 'package:kopa/cubits/team_members_cubit.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/player_profile.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// The shirt flies between the squad and the player's page.
Object playerShirtHeroTag(int playerId) => 'player-shirt-$playerId';

/// A straight, quickly settling flight instead of Material's arc.
Tween<Rect?> straightShirtFlight(Rect? begin, Rect? end) =>
    _SettlingRectTween(begin: begin, end: end);

class _SettlingRectTween extends RectTween {
  _SettlingRectTween({super.begin, super.end});

  @override
  Rect? lerp(double t) => Rect.lerp(begin, end, settleCurve.transform(t));
}

class PlayerProfilePage extends StatefulWidget {
  final UserDetails player;

  const PlayerProfilePage({
    super.key,
    required this.player,
  });

  @override
  State<PlayerProfilePage> createState() => _PlayerProfilePageState();
}

class _PlayerProfilePageState extends State<PlayerProfilePage> {
  late Future<PlayerProfile> _profile = _load();

  Future<PlayerProfile> _load() =>
      UsersRepository.getPlayerProfile(widget.player.id);

  /// Position and roles as one line: "Stopper, holdleder".
  String _roleLine(AppLocalizations l10n, UserDetails player) {
    final position = playerPositionLabel(player.position);
    final roles = [
      if (player.isTeamOwner) l10n.onboardingTeamLeader,
      if (player.isFineAdmin) l10n.teamRoleFineAdmin,
      if (player.isTeamOwner && !player.playsMatches) l10n.teamRoleNotPlaying,
    ];
    final parts = [if (position != null) position, ...roles];
    if (parts.isEmpty) return l10n.onboardingPlayer;
    return [parts.first, for (final part in parts.skip(1)) part.toLowerCase()]
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    // Follow role changes made from this page.
    final player = context.watch<TeamMembersCubit>().state.members.firstWhere(
          (member) => member.id == widget.player.id,
          orElse: () => widget.player,
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: colors.background,
        systemNavigationBarColor: colors.surface,
      ),
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Spacing.md, Spacing.xs, Spacing.md, Spacing.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RoundIconButton(
                      icon: KopaIcons.chevronLeft,
                      label: l10n.uiBack,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    TeamRoleButton(player: player),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    Spacing.md,
                    Spacing.md,
                    Spacing.md,
                    Spacing.lg + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    Center(
                      child: Hero(
                        tag: playerShirtHeroTag(player.id),
                        createRectTween: straightShirtFlight,
                        child: PlayerShirt(
                          name: player.name,
                          position: player.position,
                          width: 260,
                          showName: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Rise(
                      delay: const Duration(milliseconds: 150),
                      child: Column(
                        spacing: Spacing.xs,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              player.name,
                              textAlign: TextAlign.center,
                              style: styles.h2.copyWith(
                                fontSize: 34,
                                height: 1.1,
                                letterSpacing: -1.1,
                                fontWeight: FontWeight.w800,
                                color: colors.dirt,
                              ),
                            ),
                          ),
                          Text(
                            _roleLine(l10n, player),
                            textAlign: TextAlign.center,
                            style: styles.body.copyWith(
                              fontSize: 16,
                              height: 1.4,
                              letterSpacing: 0,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FutureBuilder<PlayerProfile>(
                      future: _profile,
                      builder: (context, snapshot) {
                        final loading =
                            snapshot.connectionState == ConnectionState.waiting;
                        if (!loading && snapshot.hasError) {
                          return ErrorMessage(
                            message: l10n.uiSomethingWentWrongPleaseTryAgain,
                            onRetry: () {
                              final profile = _load();
                              setState(() {
                                _profile = profile;
                              });
                            },
                          );
                        }
                        final profile = loading ? null : snapshot.data;
                        return _PlayerNumbers(profile: profile);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// This season's numbers and the latest match. The tiles stand ready while
/// [profile] loads, so nothing jumps under the flying shirt.
class _PlayerNumbers extends StatelessWidget {
  final PlayerProfile? profile;

  const _PlayerNumbers({required this.profile});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final summary = profile?.playerPlusSummary;
    final latest = latestPlayedMatch(profile?.matchHistory ?? const []);
    final tiles = [
      (l10n.navMatches, summary?.matchesPlayed),
      (l10n.matchTimelineGoal, summary?.goalsScored),
      (l10n.statisticsAssists, summary?.assists),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: Spacing.sm,
          children: [
            for (final (index, (label, value)) in tiles.indexed)
              Expanded(
                child: Rise(
                  delay: Duration(milliseconds: 180 + 70 * index),
                  child: _NumberTile(label: label, value: value),
                ),
              ),
          ],
        ),
        if (latest != null) ...[
          const SizedBox(height: 20),
          Rise(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.uiLatestMatch,
                      style: styles.sectionHeader.copyWith(height: 1.1),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _LatestMatch(
                  match: latest,
                  ownDesign: profile?.player.teamDetails?.logoDesign,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The newest match in [history] the player took part in that has a result.
@visibleForTesting
PlayerMatchHistoryItem? latestPlayedMatch(
    List<PlayerMatchHistoryItem> history) {
  PlayerMatchHistoryItem? latest;
  for (final match in history) {
    if (!match.participated ||
        match.homeTeamScore == null ||
        match.awayTeamScore == null) {
      continue;
    }
    if (latest == null || match.date.isAfter(latest.date)) latest = match;
  }
  return latest;
}

class _NumberTile extends StatelessWidget {
  final String label;

  /// Null while it loads.
  final int? value;

  const _NumberTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return MergeSemantics(
      child: KopaCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.xs,
          children: [
            SizedBox(
              height: 44,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value?.toString() ?? '–',
                  style: styles.h2.copyWith(
                    fontSize: 44,
                    height: 1,
                    letterSpacing: -1.4,
                    fontWeight: FontWeight.w800,
                    color: value == null ? colors.grey4 : colors.dirt,
                  ),
                ),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.bodyBold.copyWith(
                fontSize: 16,
                height: 1.25,
                letterSpacing: 0,
                fontWeight: FontWeight.w600,
                color: colors.dirt,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestMatch extends StatelessWidget {
  final PlayerMatchHistoryItem match;
  final TeamLogoDesign? ownDesign;

  const _LatestMatch({required this.match, required this.ownDesign});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final home = match.homeTeamScore!;
    final away = match.awayTeamScore!;
    final date = DateHelper.getFormattedShortWeekdayDate(match.date);

    Widget row(String name, int score, bool strong, bool own) => Row(
          children: [
            Expanded(
              child: TeamRow(
                name: name,
                strong: strong,
                badgeSize: 28,
                logoDesign: own ? ownDesign : null,
              ),
            ),
            Container(
              width: 84,
              constraints: const BoxConstraints(minHeight: 34),
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: colors.track)),
              ),
              child: Text(
                '$score',
                style: styles.bodyBold.copyWith(
                  fontSize: 20,
                  height: 1.2,
                  letterSpacing: 0,
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: colors.dirt,
                ),
              ),
            ),
          ],
        );

    return KopaCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${date[0].toUpperCase()}${date.substring(1)}',
            style: styles.bodyBold.copyWith(
              fontSize: 14,
              height: 1.25,
              letterSpacing: 0,
              fontWeight: FontWeight.w600,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 7),
          row(match.homeTeam, home, home >= away, match.isHomeTeam),
          row(match.awayTeam, away, away >= home, !match.isHomeTeam),
        ],
      ),
    );
  }
}
