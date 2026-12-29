import 'package:flutter/cupertino.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/motion/rise.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/team_members_cubit.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/scaffold/tab_page_header.dart';
import 'package:kopa/component/button/nav_bar_add_button.dart';
import 'package:kopa/component/button/tab_bar_add_button.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/team/invite_players.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/profile/player_profile_page.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

class ProfileTab extends StatelessWidget {
  final TeamMembersCubit Function()? createMembersCubit;
  const ProfileTab({super.key, this.createMembersCubit});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) =>
            (createMembersCubit?.call() ?? TeamMembersCubit())..load(),
        child: const _SquadTabView(),
      );
}

class _SquadTabView extends StatefulWidget {
  const _SquadTabView();

  @override
  State<_SquadTabView> createState() => _SquadTabViewState();
}

class _SquadTabViewState extends State<_SquadTabView> {
  static const _inviteKey = ValueKey('invite-players');

  bool _isInviting = false;

  Future<void> _invite() async {
    if (_isInviting) return;
    final messenger = AppMessenger.of(context);
    setState(() => _isInviting = true);
    final error = await sharePlayerInvite(context, source: 'squad');
    if (!mounted) return;
    setState(() => _isInviting = false);
    if (error != null) messenger.show(error);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    // Like creating a match: iPhone has the button in the tab bar, Android
    // floats it above the bar.
    final inTabBar = usesNavBarAddButton(context);
    return TabBarAddActions(
      buttonKey: _inviteKey,
      label: l10n.settingsInvitePlayers,
      icon: KopaIcons.addPlayer,
      actions: [
        if (inTabBar)
          AddAction(
            label: l10n.settingsInvitePlayers,
            icon: CupertinoIcons.person_add,
            onPressed: _invite,
          ),
      ],
      child: PageScaffold.tab(
        title: l10n.teamSquadTitle,
        floatingActionButton: inTabBar
            ? null
            : FloatingActionButton.extended(
                key: _inviteKey,
                heroTag: 'invite-players-fab',
                onPressed: _isInviting ? null : _invite,
                icon: KopaIcon(KopaIcons.addPlayer,
                    size: 24, color: colors.white),
                label: Text(_isInviting
                    ? l10n.uiFetchingLink
                    : l10n.settingsInvitePlayers),
              ),
        backgroundColor: colors.background,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: colors.background,
          systemNavigationBarColor: colors.surface,
        ),
        body: BlocConsumer<TeamMembersCubit, TeamMembersState>(
            listener: (context, state) {
          if (state.loading || state.loadFailed || state.savingUserId != null) {
            return;
          }
          final auth = context.read<AuthCubit>();
          final current = auth.state.user;
          if (current == null) return;
          for (final member in state.members) {
            if (member.id == current.id &&
                (member.isTeamOwner != current.isTeamOwner ||
                    member.isFineAdmin != current.isFineAdmin)) {
              auth.updateUser(current.withTeamRole(member.isTeamOwner,
                  isFineAdmin: member.isFineAdmin));
              break;
            }
          }
        }, builder: (context, state) {
          final cubit = context.read<TeamMembersCubit>();
          final hasRoster =
              !state.loading && !state.loadFailed && state.members.isNotEmpty;
          return RefreshIndicator.adaptive(
            onRefresh: () async {
              if (state.savingUserId == null) await cubit.load();
            },
            // One list for every state so the title always stays in place.
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                Spacing.md,
                Spacing.sm,
                Spacing.md,
                // Android: the last player scrolls clear of the button.
                Spacing.md +
                    mainTabBottomContentPadding(context) +
                    (inTabBar ? 0 : floatingButtonClearance),
              ),
              children: [
                TabPageHeader(
                  title: l10n.teamSquadTitle,
                  subtitle: hasRoster
                      ? l10n.teamSquadCount(state.members.length)
                      : null,
                ),
                const SizedBox(height: Spacing.lg),
                if (state.loading)
                  const LoadingIndicator()
                else if (state.loadFailed)
                  TextButton(
                    onPressed: cubit.load,
                    child: Text(l10n.teamSquadLoadFailed),
                  )
                else if (state.members.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
                    child: Text(l10n.teamSquadEmpty),
                  )
                else
                  for (final group in _positionGroups(l10n, state.members)) ...[
                    _RosterGroup(
                      title: group.title,
                      players: group.players,
                      startIndex: group.startIndex,
                    ),
                    const SizedBox(height: Spacing.lg),
                  ],
              ],
            ),
          );
        }),
      ),
    );
  }
}

@visibleForTesting
List<UserDetails> sortSquadByPlayerRole(List<UserDetails> squad) {
  final indexedSquad = squad.indexed.toList();
  indexedSquad.sort((a, b) {
    final roleComparison = _squadRoleSortIndex(a.$2.position)
        .compareTo(_squadRoleSortIndex(b.$2.position));
    if (roleComparison != 0) return roleComparison;

    return a.$1.compareTo(b.$1);
  });

  return indexedSquad.map((entry) => entry.$2).toList();
}

/// The squad split by line of the pitch, keeper first. [startIndex] is the
/// number of players in the groups before.
List<({String title, List<UserDetails> players, int startIndex})>
    _positionGroups(AppLocalizations l10n, List<UserDetails> squad) {
  final titles = [
    l10n.uiGoalkeeper,
    l10n.uiDefence,
    l10n.uiMidfield,
    l10n.uiAttack,
    l10n.squadNoPosition,
  ];
  final groups = [for (final _ in titles) <UserDetails>[]];
  for (final player in sortSquadByPlayerRole(squad)) {
    groups[_squadRoleSortIndex(player.position)].add(player);
  }
  var count = 0;
  return [
    for (var index = 0; index < titles.length; index++)
      if (groups[index].isNotEmpty)
        (
          title: titles[index],
          players: groups[index],
          startIndex: (count += groups[index].length) - groups[index].length,
        ),
  ];
}

int _squadRoleSortIndex(String? position) => PlayerLine.of(position).index;

/// One line of the pitch: its name, how many play there, and their shirts.
class _RosterGroup extends StatelessWidget {
  final String title;
  final List<UserDetails> players;

  /// How many players come before this group, so shirts rise one by one.
  final int startIndex;

  const _RosterGroup({
    required this.title,
    required this.players,
    required this.startIndex,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    // Two wider cards per row leave room for large text.
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
          child: Semantics(
            container: true,
            header: true,
            child: Text.rich(
              TextSpan(
                text: title,
                children: [
                  TextSpan(
                    text: '  ${players.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              style: styles.sectionHeader.copyWith(height: 1.1),
            ),
          ),
        ),
        for (var row = 0; row < players.length; row += columns)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 10 : Spacing.sm),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Spacing.sm,
                children: [
                  for (var i = row; i < row + columns; i++)
                    Expanded(
                      child: i < players.length
                          ? Rise(
                              key: ValueKey('rise-${players[i].id}'),
                              delay:
                                  Duration(milliseconds: 35 * (startIndex + i)),
                              child: _PlayerCard(player: players[i]),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PlayerCard extends StatelessWidget {
  final UserDetails player;

  const _PlayerCard({required this.player});

  void _open(BuildContext context) {
    // The pushed route sits above this tab's provider, so hand the cubit over
    // for the profile's role editor.
    final members = context.read<TeamMembersCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: members,
          child: PlayerProfilePage(player: player),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final role = player.isTeamOwner
        ? l10n.onboardingTeamLeader
        : player.isFineAdmin
            ? l10n.teamRoleFineAdmin
            : null;
    final position = playerPositionLabel(player.position)?.split(' / ').first;
    final line = role ?? position ?? l10n.onboardingPlayer;

    return Semantics(
      container: true,
      button: true,
      label: '${player.name}, $line',
      onTap: () => _open(context),
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Spacing.borderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('team-member-${player.id}'),
          onTap: () => _open(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 12),
            child: Column(
              children: [
                Hero(
                  tag: playerShirtHeroTag(player.id),
                  createRectTween: straightShirtFlight,
                  child: PlayerShirt(
                    name: player.name,
                    position: player.position,
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                Text(
                  firstNameOf(player.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.bodyBold.copyWith(
                    fontSize: 16,
                    height: 1.1,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w700,
                    color: colors.dirt,
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                Text(
                  line,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style:
                      (role == null ? styles.body : styles.bodyBold).copyWith(
                    fontSize: 12,
                    height: 1.1,
                    letterSpacing: 0,
                    fontWeight:
                        role == null ? FontWeight.w400 : FontWeight.w700,
                    color: role == null
                        ? colors.textSecondary
                        : colors.successForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
