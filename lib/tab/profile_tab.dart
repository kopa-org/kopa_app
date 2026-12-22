import 'package:flutter/cupertino.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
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
      icon: CupertinoIcons.person_add,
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
                backgroundColor: AppColors.matchDetailsHeader,
                foregroundColor: colors.white,
                onPressed: _isInviting ? null : _invite,
                icon: const Icon(Icons.person_add_alt_1_rounded),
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
                    (inTabBar ? 0 : 72),
              ),
              children: [
                TabPageHeader(
                  title: l10n.teamSquadTitle,
                  subtitle: hasRoster
                      ? l10n.teamSquadCount(state.members.length)
                      : null,
                ),
                const SizedBox(height: 20),
                if (state.loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: Spacing.xxl),
                    child: AppSpinner(),
                  )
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
                  ..._positionGroups(l10n, state.members).expand((group) => [
                        _RosterGroupTitle(
                            title: group.title, count: group.players.length),
                        const SizedBox(height: Spacing.sm),
                        _RosterCard(squad: group.players),
                        const SizedBox(height: Spacing.lg),
                      ]),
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

/// The squad split into one box per line of the pitch, keeper first.
List<({String title, List<UserDetails> players})> _positionGroups(
    AppLocalizations l10n, List<UserDetails> squad) {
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
  return [
    for (var index = 0; index < titles.length; index++)
      if (groups[index].isNotEmpty)
        (title: titles[index], players: groups[index]),
  ];
}

class _RosterGroupTitle extends StatelessWidget {
  final String title;
  final int count;

  const _RosterGroupTitle({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: styles.caption.copyWith(
              color: appColors.textSecondary,
              fontWeight: FontWeight.w800,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Text(
            '$count',
            style: styles.caption.copyWith(color: appColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

int _squadRoleSortIndex(String? position) {
  final value = position?.toLowerCase().trim() ?? '';
  if (value.isEmpty) return 4;

  if (value.contains('goalkeeper') ||
      value.contains('keeper') ||
      value.contains('målmand') ||
      value.contains('maalmand') ||
      value.contains('malmand')) {
    return 0;
  }

  if (value.contains('centre_back') ||
      value.contains('center_back') ||
      value.contains('back_wingback') ||
      value.contains('midterforsvar') ||
      value.contains('stopper') ||
      value.contains('forsvar') ||
      value.contains('defender') ||
      value.contains('defence') ||
      value.contains('defense') ||
      value.contains('back')) {
    return 1;
  }

  if (value.contains('defensive_midfield') ||
      value.contains('midfield') ||
      value.contains('midtbane') ||
      value.contains('midt') ||
      value.contains('cm') ||
      value.contains('dm') ||
      value.contains('om')) {
    return 2;
  }

  if (value.contains('wing') ||
      value.contains('striker') ||
      value.contains('angreb') ||
      value.contains('angriber') ||
      value.contains('attack') ||
      value.contains('forward')) {
    return 3;
  }

  return 4;
}

class _RosterCard extends StatelessWidget {
  final List<UserDetails> squad;

  const _RosterCard({required this.squad});

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: appColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (var index = 0; index < squad.length; index++)
            _RosterRow(
              player: squad[index],
              showDivider: index < squad.length - 1,
            ),
        ],
      ),
    );
  }
}

class _RosterRow extends StatelessWidget {
  final UserDetails player;
  final bool showDivider;

  const _RosterRow({
    required this.player,
    required this.showDivider,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>() ?? AppColors.light;
    final styles = theme.extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final teamRole = !player.isTeamOwner
        ? l10n.onboardingPlayer
        : player.playsMatches
            ? l10n.onboardingTeamLeader
            : '${l10n.onboardingTeamLeader} · ${l10n.teamRoleNotPlaying}';
    final role =
        player.isFineAdmin ? '$teamRole · ${l10n.teamRoleFineAdmin}' : teamRole;
    final rawPosition = player.position?.trim();
    // Known positions are API values ("centre_back"); show their name. Older
    // free-text positions are shown as typed.
    final position = inFormPositions.contains(rawPosition)
        ? inFormPositionLabel(rawPosition)
        : rawPosition;

    return Material(
      color: appColors.surface,
      child: InkWell(
        key: ValueKey('team-member-${player.id}'),
        onTap: () {
          // The pushed route sits above this tab's provider, so hand the
          // cubit over for the profile's role editor.
          final members = context.read<TeamMembersCubit>();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: members,
                child: PlayerProfilePage(player: player),
              ),
            ),
          );
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    bottom: BorderSide(color: appColors.offWhite),
                  )
                : null,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: Spacing.md,
          ),
          child: Row(
            children: [
              _RosterAvatar(player: player),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.subtitle2.copyWith(
                        color: appColors.dirt,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      position == null || position.isEmpty
                          ? role
                          : '$position · $role',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.body3.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_right,
                size: 18,
                color: appColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RosterAvatar extends StatelessWidget {
  final UserDetails player;

  const _RosterAvatar({required this.player});

  @override
  Widget build(BuildContext context) =>
      AppAvatar.forName(player.name, radius: 22);
}
