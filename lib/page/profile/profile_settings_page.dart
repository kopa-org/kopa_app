import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/settings/settings_list.dart';
import 'package:kopa/cubits/analytics_preference_cubit.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/team_settings_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/profile/edit_position_sheet.dart';
import 'package:kopa/page/profile/match_settings_page.dart';
import 'package:kopa/page/profile/season_settings_page.dart';
import 'package:kopa/page/profile/team_logo_design_page.dart';
import 'package:kopa/page/team/team_tasks_page.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';

/// Profile & settings hub. Settings are grouped by category; each row shows
/// the current value and opens a focused sub-page.
typedef UpdatePlaysMatches = Future<UserDetails> Function({
  required int teamId,
  required int userId,
  required bool playsMatches,
});

typedef UpdateTeamFeatures = Future<TeamDetails> Function({
  required int teamId,
  required List<String> disabledFeatures,
});

class ProfileSettingsPage extends StatelessWidget {
  final TeamSettingsCubit Function(BuildContext context)? createSettingsCubit;
  final Future<UserDetails> Function(String position)? updatePosition;
  final UpdatePlaysMatches? updatePlaysMatches;
  final UpdateTeamFeatures? updateTeamFeatures;

  const ProfileSettingsPage({
    super.key,
    this.createSettingsCubit,
    this.updatePosition,
    this.updatePlaysMatches,
    this.updateTeamFeatures,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TeamSettingsCubit>(
          create: (context) {
            final user = context.read<AuthCubit>().state.user;
            final cubit = createSettingsCubit?.call(context) ??
                TeamSettingsCubit(
                  teamId: user?.teamDetails?.id,
                  team: user?.teamDetails,
                  onTeamSaved: (_) => context.read<AuthCubit>().init(),
                );
            if (user?.canManageTeam == true) cubit.loadPendingJoinRequests();
            return cubit;
          },
        ),
        BlocProvider<AnalyticsPreferenceCubit>(
          create: (_) => AnalyticsPreferenceCubit()..load(),
        ),
      ],
      child: _ProfileSettingsView(
        updatePosition: updatePosition ?? UsersRepository.updatePosition,
        updatePlaysMatches:
            updatePlaysMatches ?? UsersRepository.updatePlaysMatches,
        updateTeamFeatures:
            updateTeamFeatures ?? UsersRepository.updateTeamFeatures,
      ),
    );
  }
}

class _ProfileSettingsView extends StatefulWidget {
  final Future<UserDetails> Function(String position) updatePosition;
  final UpdatePlaysMatches updatePlaysMatches;
  final UpdateTeamFeatures updateTeamFeatures;

  const _ProfileSettingsView({
    required this.updatePosition,
    required this.updatePlaysMatches,
    required this.updateTeamFeatures,
  });

  @override
  State<_ProfileSettingsView> createState() => _ProfileSettingsViewState();
}

class _ProfileSettingsViewState extends State<_ProfileSettingsView> {
  bool _isLoggingOut = false;
  bool _isSavingPosition = false;
  String? _errorMessage;

  /// The choice being saved, shown at once; null when nothing is in flight.
  bool? _savingPlaysMatches;
  List<String>? _savingDisabledFeatures;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final user = context.watch<AuthCubit>().state.user;
    final settings = context.watch<TeamSettingsCubit>().state;
    final canManage = user?.canManageTeam == true;
    final pending = settings.pendingJoinRequests ?? 0;
    final team = user?.teamDetails;
    // Only what Kopa has given the team can be switched on or off.
    final features = [
      for (final feature in _TeamFeature.all)
        if (team?.availableFeatures.contains(feature.key) == true) feature,
    ];
    final disabledFeatures =
        _savingDisabledFeatures ?? team?.disabledFeatures ?? const <String>[];

    return PageScaffold(
      title: l10n.uiSettings,
      showBackButton: true,
      backgroundColor: colors.background,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Spacing.md,
          Spacing.lg,
          Spacing.md,
          Spacing.xl,
        ),
        children: [
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Spacing.itemGap),
              child: Text(
                _errorMessage!,
                style: styles.body.copyWith(color: colors.error),
              ),
            ),
          if (user != null)
            _IdentityCard(
              user: user,
              savingPosition: _isSavingPosition,
              onEdit: _editPosition,
            ),
          if (canManage && pending > 0) ...[
            const SizedBox(height: Spacing.itemGap),
            _PendingRequestsCard(
              count: pending,
              onTap: _openJoinRequests,
            ),
          ],
          if (canManage) ...[
            const SizedBox(height: Spacing.lg),
            SettingsSection(
              title: l10n.settingsSectionMatches,
              children: [
                SettingsRow(
                  key: const ValueKey('profile-settings-match-day'),
                  icon: Icons.how_to_reg_rounded,
                  tone: SettingsTone.matches,
                  title: l10n.settingsMatchDayTitle,
                  subtitle: _matchDaySummary(l10n, settings),
                  onTap: _openMatchSettings,
                ),
                SettingsRow(
                  key: const ValueKey('profile-settings-team-tasks'),
                  icon: Icons.checklist_rounded,
                  tone: SettingsTone.matches,
                  title: l10n.teamTasksTitle,
                  subtitle: l10n.settingsTasksSubtitle,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeamTasksPage()),
                  ),
                ),
              ],
            ),
          ],
          // Only leaders can be on the team without playing.
          if (user != null && user.isTeamOwner && user.teamDetails != null) ...[
            const SizedBox(height: Spacing.lg),
            SettingsSection(
              title: l10n.settingsSectionMe,
              children: [
                _SwitchRow(
                  rowKey: const ValueKey('profile-settings-plays-matches'),
                  icon: Icons.directions_run_rounded,
                  tone: SettingsTone.matches,
                  title: l10n.settingsPlaysMatchesTitle,
                  subtitle: l10n.settingsPlaysMatchesSubtitle,
                  value: _savingPlaysMatches ?? user.playsMatches,
                  onChanged: _savingPlaysMatches != null
                      ? null
                      : (value) => _setPlaysMatches(user, value),
                ),
              ],
            ),
          ],
          if (canManage && features.isNotEmpty) ...[
            const SizedBox(height: Spacing.lg),
            SettingsSection(
              title: l10n.settingsSectionFeatures,
              children: [
                for (final feature in features)
                  _SwitchRow(
                    rowKey: ValueKey('profile-settings-feature-${feature.key}'),
                    icon: feature.icon,
                    tone: feature.tone,
                    title: feature.title(l10n),
                    subtitle: feature.subtitle(l10n),
                    value: !disabledFeatures.contains(feature.key),
                    onChanged: _savingDisabledFeatures != null
                        ? null
                        : (value) => _setFeature(feature.key, value),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.md,
                Spacing.sm,
                Spacing.md,
                0,
              ),
              child: Text(
                l10n.settingsFeaturesHint,
                style: styles.caption.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
          if (canManage) ...[
            const SizedBox(height: Spacing.lg),
            SettingsSection(
              title: l10n.settingsSectionSeason,
              children: [
                SettingsRow(
                  key: const ValueKey('profile-settings-season'),
                  icon: Icons.calendar_month_rounded,
                  tone: SettingsTone.season,
                  title: l10n.uiImportMatchSchedule,
                  subtitle: l10n.settingsSeasonSubtitle,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SeasonSettingsPage(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            SettingsSection(
              title: l10n.settingsSectionTeam,
              children: [
                SettingsRow(
                  key: const ValueKey('profile-settings-team-logo'),
                  icon: Icons.shield_outlined,
                  tone: SettingsTone.team,
                  title: l10n.settingsTeamLogoTitle,
                  subtitle: l10n.settingsTeamLogoSubtitle,
                  onTap: _openTeamLogoEditor,
                ),
                SettingsRow(
                  key: const ValueKey('profile-settings-join-requests'),
                  icon: Icons.group_add_outlined,
                  tone: SettingsTone.team,
                  title: l10n.uiApproveNewPlayers,
                  subtitle: settings.pendingJoinRequests == null
                      ? null
                      : pending > 0
                          ? l10n.settingsJoinRequestsPending(pending)
                          : l10n.settingsJoinRequestsNone,
                  trailing: pending > 0 ? SettingsCountBadge(pending) : null,
                  onTap: _openJoinRequests,
                ),
              ],
            ),
          ],
          const SizedBox(height: Spacing.lg),
          SettingsSection(
            title: l10n.settingsSectionPrivacy,
            children: [
              BlocBuilder<AnalyticsPreferenceCubit, bool?>(
                builder: (context, enabled) {
                  final cubit = context.read<AnalyticsPreferenceCubit>();
                  return _SwitchRow(
                    rowKey: const ValueKey('profile-settings-analytics'),
                    switchKey:
                        const ValueKey('profile-settings-analytics-toggle'),
                    icon: Icons.insights_rounded,
                    tone: SettingsTone.neutral,
                    title: l10n.settingsAnalyticsTitle,
                    subtitle: l10n.settingsAnalyticsSubtitle,
                    value: enabled ?? true,
                    onChanged: enabled == null ? null : cubit.setEnabled,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: Spacing.xl),
          SizedBox(
            height: 52,
            child: TextButton(
              key: const ValueKey('profile-settings-logout'),
              style: TextButton.styleFrom(
                backgroundColor: colors.surface,
                foregroundColor: colors.error,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _isLoggingOut ? null : _logout,
              child: _isLoggingOut
                  ? const AppSpinner()
                  : Text(
                      l10n.uiLogOut,
                      style: styles.subtitle2.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String _matchDaySummary(AppLocalizations l10n, TeamSettingsState settings) {
    final mode = switch (settings.rsvpSelectionMode) {
      TeamDetails.teamLeaderSelection => l10n.teamRsvpLeaderOption,
      TeamDetails.squadSelection => l10n.teamRsvpSquadOption,
      _ => l10n.teamRsvpFirstComeOption,
    };
    final firstCome =
        settings.rsvpSelectionMode != TeamDetails.teamLeaderSelection &&
            settings.rsvpSelectionMode != TeamDetails.squadSelection;
    final max = settings.maxSignups;
    final minutes = settings.meetingOffsetMinutes;
    return [
      mode,
      if (firstCome && max != null) l10n.settingsSignupLimitSummary(max),
      if (minutes != null && minutes != 0) l10n.settingsMeetingSummary(minutes),
    ].join(' · ');
  }

  Future<void> _editPosition() async {
    final current = context.read<AuthCubit>().state.user?.position;
    final selected = await showEditPositionSheet(context, current: current);
    if (!mounted || selected == null || selected == current) return;

    setState(() {
      _isSavingPosition = true;
      _errorMessage = null;
    });
    try {
      final user = await widget.updatePosition(selected);
      if (!mounted) return;
      context.read<AuthCubit>().updateUser(user);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage =
          AppLocalizations.of(context)!.uiCouldNotSaveThePositionTry);
    } finally {
      if (mounted) setState(() => _isSavingPosition = false);
    }
  }

  Future<void> _setPlaysMatches(UserDetails user, bool playsMatches) async {
    final teamId = user.teamDetails?.id;
    if (teamId == null) return;
    final auth = context.read<AuthCubit>();

    setState(() {
      _savingPlaysMatches = playsMatches;
      _errorMessage = null;
    });
    try {
      final updated = await widget.updatePlaysMatches(
        teamId: teamId,
        userId: user.id,
        playsMatches: playsMatches,
      );
      if (!mounted) return;
      auth.updateUser(updated);
      AppAnalytics.logEvent(
        'plays_matches_changed',
        parameters: {'plays_matches': playsMatches},
      );
    } catch (_) {
      if (!mounted) return;
      setState(() =>
          _errorMessage = AppLocalizations.of(context)!.settingsSaveFailed);
    } finally {
      if (mounted) setState(() => _savingPlaysMatches = null);
    }
  }

  Future<void> _setFeature(String key, bool enabled) async {
    final auth = context.read<AuthCubit>();
    final user = auth.state.user;
    final team = user?.teamDetails;
    if (user == null || team == null) return;

    final disabled = [
      for (final feature in team.disabledFeatures)
        if (feature != key) feature,
      if (!enabled) key,
    ];
    setState(() {
      _savingDisabledFeatures = disabled;
      _errorMessage = null;
    });
    try {
      final saved = await widget.updateTeamFeatures(
        teamId: team.id,
        disabledFeatures: disabled,
      );
      if (!mounted) return;
      // The switches follow the saved team; the tabs follow through the
      // feature stream, which the server nudges on this change.
      auth.updateUser(user.withTeam(saved));
      AppAnalytics.logEvent(
        'team_feature_changed',
        parameters: {'feature': key, 'enabled': enabled},
      );
    } catch (_) {
      if (!mounted) return;
      setState(() =>
          _errorMessage = AppLocalizations.of(context)!.settingsSaveFailed);
    } finally {
      if (mounted) setState(() => _savingDisabledFeatures = null);
    }
  }

  Future<void> _openMatchSettings() async {
    final cubit = context.read<TeamSettingsCubit>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const MatchSettingsPage(),
        ),
      ),
    );
  }

  Future<void> _openJoinRequests() async {
    final cubit = context.read<TeamSettingsCubit>();
    await context.push(AppRouter.teamJoinRequests);
    if (!mounted) return;
    await cubit.loadPendingJoinRequests();
  }

  Future<void> _openTeamLogoEditor() async {
    final user = context.read<AuthCubit>().state.user;
    final team = user?.teamDetails;
    if (user?.canManageTeam != true || team == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TeamLogoDesignPage(
          teamId: team.id,
          teamName: team.title,
          initialDesign: team.logoDesign,
        ),
      ),
    );
  }

  Future<void> _logout() async {
    setState(() {
      _isLoggingOut = true;
      _errorMessage = null;
    });

    try {
      await context.read<AuthCubit>().logout();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoggingOut = false;
        _errorMessage = AppLocalizations.of(context)!.uiCouldNotLogOut;
      });
    }
  }
}

class _IdentityCard extends StatelessWidget {
  final UserDetails user;
  final bool savingPosition;
  final VoidCallback onEdit;

  const _IdentityCard({
    required this.user,
    required this.savingPosition,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final team = user.teamDetails;
    final position = _positionLabel(user.position);

    return Container(
      padding: Spacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Spacing.borderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar.forName(user.name, radius: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.h4.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      position ?? l10n.uiChoosePosition,
                      style: styles.body3.copyWith(
                        color: position == null
                            ? colors.primary
                            : colors.textSecondary,
                        fontWeight: position == null ? FontWeight.w700 : null,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 44,
                height: 44,
                child: savingPosition
                    ? const Center(child: AppSpinner())
                    : IconButton(
                        key: const ValueKey('profile-settings-edit-profile'),
                        tooltip: l10n.uiChoosePosition,
                        onPressed: onEdit,
                        color: colors.primary,
                        icon: const Icon(Icons.edit_outlined, size: 22),
                      ),
              ),
            ],
          ),
          if (team != null) ...[
            const SizedBox(height: Spacing.md),
            Container(
              padding: const EdgeInsets.all(Spacing.itemGap),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
              ),
              child: Row(
                children: [
                  TeamAvatar(
                    teamName: team.title,
                    teamId: team.id,
                    logoDesign: team.logoDesign,
                    radius: 20,
                  ),
                  const SizedBox(width: Spacing.itemGap),
                  Expanded(
                    child: Text(
                      team.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.subtitle2.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  _RoleChip(
                    label: user.canManageTeam
                        ? l10n.onboardingTeamLeader
                        : l10n.onboardingPlayer,
                    emphasized: user.canManageTeam,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String? _positionLabel(String? position) {
    final value = position?.trim();
    if (value == null || value.isEmpty) return null;
    return inFormPositions.contains(value) ? inFormPositionLabel(value) : value;
  }
}

class _RoleChip extends StatelessWidget {
  final String label;
  final bool emphasized;

  const _RoleChip({required this.label, required this.emphasized});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: emphasized ? colors.primary : colors.lightGrass65,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
      ),
      child: Text(
        label,
        style: styles.caption.copyWith(
          color: emphasized ? colors.white : colors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PendingRequestsCard extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _PendingRequestsCard({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final background =
        Color.alphaBlend(colors.sunset.withValues(alpha: .18), colors.surface);

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(Spacing.borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('profile-settings-pending-requests'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.sunset,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.person_add_alt_1_rounded,
                  size: 20,
                  color: colors.dirt,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsPendingBannerTitle(count),
                      style: styles.subtitle2.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.settingsPendingBannerBody,
                      style: styles.body3.copyWith(color: colors.textPrimary),
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_right,
                size: 18,
                color: colors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An optional part of the app a team leader can switch off for the team.
class _TeamFeature {
  /// The server's name for the feature.
  final String key;
  final IconData icon;
  final SettingsTone tone;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) subtitle;

  const _TeamFeature({
    required this.key,
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
  });

  static final all = [
    _TeamFeature(
      key: 'statistics',
      icon: Icons.bar_chart_rounded,
      tone: SettingsTone.season,
      title: (l10n) => l10n.settingsFeatureStatisticsTitle,
      subtitle: (l10n) => l10n.settingsFeatureStatisticsSubtitle,
    ),
    _TeamFeature(
      key: 'fine_box',
      icon: Icons.savings_outlined,
      tone: SettingsTone.fines,
      title: (l10n) => l10n.settingsFeatureFineBoxTitle,
      subtitle: (l10n) => l10n.settingsFeatureFineBoxSubtitle,
    ),
  ];
}

/// A settings row whose whole surface flips a switch.
///
/// Screen readers get one node: the row's title and subtitle, the switch's
/// state, and a tap that flips it. Without the merge the switch is a
/// separate, unnamed control.
class _SwitchRow extends StatelessWidget {
  final Key rowKey;
  final Key? switchKey;
  final IconData icon;
  final SettingsTone tone;
  final String title;
  final String subtitle;
  final bool value;

  /// Null while a change is being saved.
  final ValueChanged<bool>? onChanged;

  const _SwitchRow({
    required this.rowKey,
    this.switchKey,
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;

    return MergeSemantics(
      child: SettingsRow(
        key: rowKey,
        icon: icon,
        tone: tone,
        title: title,
        subtitle: subtitle,
        showChevron: false,
        onTap: onChanged == null ? null : () => onChanged(!value),
        trailing: Switch.adaptive(
          key: switchKey,
          value: value,
          activeTrackColor: AppColors.of(context).primary,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
