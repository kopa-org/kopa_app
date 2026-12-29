import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/chip/filter_chips.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/in_form_cubit.dart';
import 'package:kopa/cubits/in_form_state.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/season_details.dart';
import 'package:kopa/model/season_stats.dart';
import 'package:kopa/page/in_form/in_form_player_page.dart';
import 'package:kopa/page/in_form/in_form_points_system_page.dart';
import 'package:kopa/page/in_form/in_form_ui.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/spacing.dart';

/// "I form" as a page of its own, for links from outside the statistics tab.
class InFormPage extends StatelessWidget {
  const InFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = context.read<AuthCubit>().state.user;
    final teamId = user?.teamDetails?.id;

    return PageScaffold(
      title: l10n.statisticsTabInForm,
      showTopBar: false,
      useBottomSafeArea: false,
      body: teamId == null
          ? Center(child: Text(l10n.uiNoTeamSelected))
          : BlocProvider(
              create: (_) => InFormCubit(ownUserId: user?.id)..load(teamId),
              child: Builder(
                builder: (context) => RefreshIndicator.adaptive(
                  color: context.colors.grass,
                  onRefresh: context.read<InFormCubit>().refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      top: Spacing.sm,
                      bottom: Spacing.lg + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: Spacing.md),
                        child:
                            StatSubpageHeader(title: l10n.statisticsTabInForm),
                      ),
                      const SizedBox(height: Spacing.md),
                      const InFormSection(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// The user's place, and the table. Reads the [InFormCubit] above it, and
/// lies in a scroll view that runs to the screen's edges.
class InFormSection extends StatefulWidget {
  /// Shows a season; by default only here. The statistics tab passes its own,
  /// so all its tabs change together. Null is the active season.
  final ValueChanged<SeasonDetails?>? onSeasonSelected;

  const InFormSection({super.key, this.onSeasonSelected});

  @override
  State<InFormSection> createState() => _InFormSectionState();
}

class _InFormSectionState extends State<InFormSection> {
  bool _savingPosition = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    const gutter = EdgeInsets.symmetric(horizontal: Spacing.md);

    return BlocBuilder<InFormCubit, InFormState>(
      builder: (context, state) {
        final cubit = context.read<InFormCubit>();
        final rows = state.leaderboard?.rows ?? const <InFormLeaderboardRow>[];
        final season = state.selectedSeason;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: gutter,
              child: RiseIn(
                child: _OwnPlace(
                  rows: rows,
                  userId: user?.id,
                  latest: state.ownLatestMatch,
                ),
              ),
            ),
            if (user != null && user.position == null) ...[
              const SizedBox(height: Spacing.itemGap),
              Padding(
                padding: gutter,
                child: _PositionPrompt(
                  saving: _savingPosition,
                  onSelected: _savePosition,
                ),
              ),
            ],
            const SizedBox(height: Spacing.md),
            Padding(
              padding: gutter,
              child: SectionHeader(
                title: l10n.uiTable,
                trailing: _PointsLink(onPressed: _openPointsSystem),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: Spacing.md),
              child: Row(
                spacing: Spacing.sm,
                children: [
                  Expanded(
                    child: FilterChips(
                      padding: const EdgeInsets.only(left: Spacing.md),
                      labels: [
                        for (final period in InFormPeriod.values) period.label,
                      ],
                      selectedIndex: state.period.index,
                      onSelected: (i) =>
                          cubit.selectPeriod(InFormPeriod.values[i]),
                    ),
                  ),
                  _FilterButton(
                    active: state.position != null || state.isViewingPastSeason,
                    onPressed: () => _openFilters(state),
                  ),
                ],
              ),
            ),
            if (state.position != null || state.isViewingPastSeason) ...[
              const SizedBox(height: Spacing.xs),
              Padding(
                padding: gutter,
                child: Wrap(
                  spacing: Spacing.sm,
                  runSpacing: Spacing.xs,
                  children: [
                    if (state.position case final position?)
                      _ActiveFilter(
                        label: inFormPositionLabel(position),
                        onRemoved: () => cubit.selectPosition(null),
                      ),
                    if (state.isViewingPastSeason && season != null)
                      _ActiveFilter(
                        label: season.name,
                        onRemoved: () => _showSeason(null),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: Spacing.sm),
            Padding(padding: gutter, child: _table(context, state, user?.id)),
          ],
        );
      },
    );
  }

  Widget _table(BuildContext context, InFormState state, int? userId) {
    final l10n = AppLocalizations.of(context)!;
    final rows = state.leaderboard?.rows ?? const <InFormLeaderboardRow>[];

    switch (state.status) {
      case InFormStatus.failure:
        return ErrorMessage(
          message: state.errorMessage ?? l10n.uiCouldNotFetchInForm,
          onRetry: () => context.read<InFormCubit>().load(state.teamId!),
        );
      case InFormStatus.empty:
        return KopaCard(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Text(
            state.position == null
                ? l10n.uiNoPointsYetRecordMatchData
                : l10n.uiNoPointsInTheSelectedPeriod,
            textAlign: TextAlign.center,
            style: context.text(16, height: 1.4),
          ),
        );
      case InFormStatus.initial || InFormStatus.loading when rows.isEmpty:
        return const LoadingIndicator();
      case InFormStatus.initial || InFormStatus.loading || InFormStatus.loaded:
        final loading = state.status != InFormStatus.loaded;
        // The old table stays, faded, until the new filter's is in.
        return IgnorePointer(
          ignoring: loading,
          child: AnimatedOpacity(
            duration: context.motion(200),
            opacity: loading ? .45 : 1,
            child: InFormLeagueTable(
              rows: rows,
              currentUserId: userId,
              onPlayerTap: _openPlayer,
            ),
          ),
        );
    }
  }

  void _showSeason(SeasonDetails? season) {
    final onSeasonSelected = widget.onSeasonSelected;
    if (onSeasonSelected != null) {
      onSeasonSelected(season);
      return;
    }
    final cubit = context.read<InFormCubit>();
    unawaited(
        season == null ? cubit.showActiveSeason() : cubit.selectSeason(season));
  }

  Future<void> _openFilters(InFormState state) async {
    final cubit = context.read<InFormCubit>();
    final choice = await showModalBottomSheet<_FilterChoice>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.background,
      builder: (_) => _FilterSheet(state: state),
    );
    if (choice == null || !mounted) return;

    final season = choice.season;
    if (season == null) {
      await cubit.selectPosition(choice.position);
      return;
    }
    // A season only means something for the season's table.
    _showSeason(season);
    await cubit.selectPeriod(InFormPeriod.currentSeason);
  }

  void _openPlayer(InFormLeaderboardRow row) {
    final cubit = context.read<InFormCubit>();
    final state = cubit.state;
    final season = state.selectedSeason;
    // Over the tab bar: the player's matches are a page to go back from.
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => InFormPlayerPage(
          teamId: state.teamId!,
          row: row,
          period: state.period,
          seasonId: state.requestSeasonId,
          periodLabel:
              state.period == InFormPeriod.currentSeason && season != null
                  ? season.name
                  : null,
          // Match edits change everyone's totals, so refresh the table.
          onScoresChanged: cubit.refresh,
        ),
      ),
    );
  }

  void _openPointsSystem() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InFormPointsSystemPage(
          initialPosition: context.read<AuthCubit>().state.user?.position,
        ),
      ),
    );
  }

  Future<void> _savePosition(String position) async {
    final auth = context.read<AuthCubit>();
    final messenger = AppMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    setState(() => _savingPosition = true);
    try {
      auth.updateUser(await UsersRepository.updatePosition(position));
    } catch (_) {
      messenger.show(l10n.uiCouldNotSaveThePositionTry);
    } finally {
      if (mounted) setState(() => _savingPosition = false);
    }
  }
}

/// "Hvem er i form?": the user's own place and points, and what their latest
/// match gave.
class _OwnPlace extends StatefulWidget {
  final List<InFormLeaderboardRow> rows;
  final int? userId;
  final InFormMatchBreakdown? latest;

  const _OwnPlace({
    required this.rows,
    required this.userId,
    required this.latest,
  });

  @override
  State<_OwnPlace> createState() => _OwnPlaceState();
}

class _OwnPlaceState extends State<_OwnPlace> {
  bool _open = false;

  /// "4,5 op til nr. 3", or the lead down to number two.
  String? _gap(AppLocalizations l10n, int index) {
    final rows = widget.rows;
    if (rows.length < 2) return null;
    final own = rows[index];
    final other = index == 0 ? rows[1] : rows[index - 1];
    final gap = (other.total - own.total).abs();
    if (gap == 0) return l10n.inFormLevelWith(other.rank);
    return index == 0
        ? l10n.inFormDownTo(inFormNumber(gap), other.rank)
        : l10n.inFormUpTo(inFormNumber(gap), other.rank);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final index = widget.rows.indexWhere((row) => row.userId == widget.userId);
    final own = index < 0 ? null : widget.rows[index];
    final gap = own == null ? null : _gap(l10n, index);
    final latest = own == null ? null : widget.latest;
    // The hand gives way when the text needs the room.
    final roomForHand = MediaQuery.textScalerOf(context).scale(1) < 1.3;

    return KopaCard(
      key: const ValueKey('in-form-hero'),
      borderRadius: 20,
      padding: EdgeInsets.zero,
      clip: true,
      boxShadow: [
        BoxShadow(
          color: colors.floatingShadow,
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: colors.lightGrass,
            constraints: const BoxConstraints(minHeight: 141),
            child: Stack(
              children: [
                if (roomForHand)
                  Positioned(
                    right: 4,
                    bottom: 0,
                    child: ExcludeSemantics(
                      child: SvgPicture.asset(
                        'assets/illustrations/kopa_stat_votes.svg',
                        height: 124,
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    14,
                    roomForHand ? 112 : 16,
                    18,
                  ),
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.uiWhoIsNinForm,
                          style: context.text(
                            16,
                            weight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (own == null)
                          Text(
                            l10n.uiMatchDataStreaksAndBonusesIn,
                            style: context.text(16, height: 1.4),
                          )
                        else
                          Row(
                            spacing: 14,
                            children: [
                              Flexible(
                                  child: BigNumber('${own.rank}.', size: 80)),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.uiPoints(inFormNumber(own.total)),
                                      style: context.text(
                                        20,
                                        weight: FontWeight.w700,
                                        height: 1.2,
                                        spacing: -.6,
                                      ),
                                    ),
                                    if (gap != null)
                                      Text(
                                        gap,
                                        style: context.text(14, height: 1.4),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (latest != null) ...[
            MergeSemantics(
              child: Semantics(
                button: true,
                expanded: _open,
                child: InkWell(
                  key: const ValueKey('in-form-latest'),
                  onTap: () => setState(() => _open = !_open),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 56),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: Text(
                            l10n.inFormYourLatestMatch,
                            style: context.text(16, weight: FontWeight.w600),
                          ),
                        ),
                        InFormPointsPill(latest.total),
                        AnimatedRotation(
                          turns: _open ? .5 : 0,
                          duration: context.motion(200),
                          child:
                              const KopaIcon(KopaIcons.chevronDown, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: context.motion(200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: !_open
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Column(
                        children: [
                          for (final entry in latest.entries) ...[
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: colors.background,
                            ),
                            InFormScoreLine(
                              label: entry.description,
                              value: entry.value,
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Sådan får du point ›"
class _PointsLink extends StatelessWidget {
  final VoidCallback onPressed;

  const _PointsLink({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = context.colors.successForeground;
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .55),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: color,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Flexible(
              child: Text(
                AppLocalizations.of(context)!.inFormSeeHowPointsWork,
                textAlign: TextAlign.end,
                style: context.text(16, weight: FontWeight.w600, color: color),
              ),
            ),
            KopaIcon(KopaIcons.chevronRight, size: 16, color: color),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final bool active;
  final VoidCallback onPressed;

  const _FilterButton({required this.active, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton(
      key: const ValueKey('in-form-filter'),
      tooltip: AppLocalizations.of(context)!.inFormFilter,
      isSelected: active,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: active ? colors.dirt : colors.surface,
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: EdgeInsets.zero,
        shape: const CircleBorder(),
      ),
      icon: KopaIcon(
        KopaIcons.filters,
        size: 20,
        color: active ? colors.white : colors.dirt,
      ),
    );
  }
}

/// A filter that narrows the table, with a cross to take it off again.
class _ActiveFilter extends StatelessWidget {
  final String label;
  final VoidCallback onRemoved;

  const _ActiveFilter({required this.label, required this.onRemoved});

  @override
  Widget build(BuildContext context) => InputChip(
        label: Text(
          label,
          style: context.text(14, weight: FontWeight.w700),
        ),
        backgroundColor: context.colors.surface,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        materialTapTargetSize: MaterialTapTargetSize.padded,
        onPressed: onRemoved,
        onDeleted: onRemoved,
        deleteIcon: KopaIcon(
          KopaIcons.close,
          size: 14,
          color: context.colors.dirt,
        ),
      );
}

/// A position (null for all of them), or a season.
typedef _FilterChoice = ({String? position, SeasonDetails? season});

class _FilterSheet extends StatelessWidget {
  final InFormState state;

  const _FilterSheet({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final season = state.period == InFormPeriod.currentSeason
        ? state.selectedSeason
        : null;

    Widget pill(String label, bool selected, _FilterChoice choice) =>
        InFormChoicePill(
          label: label,
          selected: selected,
          onTap: () => Navigator.of(context).pop(choice),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.uiChoosePosition, style: context.styles.sectionHeader),
            const SizedBox(height: Spacing.itemGap),
            Wrap(
              spacing: Spacing.sm,
              runSpacing: Spacing.sm,
              children: [
                pill(
                  l10n.uiAllPositions,
                  state.position == null,
                  (position: null, season: null),
                ),
                for (final position in inFormPositions)
                  pill(
                    inFormPositionLabel(position),
                    state.position == position,
                    (position: position, season: null),
                  ),
              ],
            ),
            if (state.seasons.length > 1) ...[
              const SizedBox(height: Spacing.lg),
              Text(
                l10n.matchSeasonPickerTitle,
                style: context.styles.sectionHeader,
              ),
              const SizedBox(height: Spacing.itemGap),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: [
                  for (final item in state.seasons)
                    pill(
                      item.name,
                      item.id == season?.id,
                      (position: null, season: item),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PositionPrompt extends StatelessWidget {
  final bool saving;
  final ValueChanged<String> onSelected;

  const _PositionPrompt({required this.saving, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return KopaCard(
      color: context.colors.lightSky65,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.uiWhichPositionDoYouPlay,
            style: context.text(16, weight: FontWeight.w700),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            l10n.uiYourPositionGivesThePointRules,
            style: context.text(14, height: 1.4),
          ),
          const SizedBox(height: Spacing.itemGap),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: [
              for (final position in inFormPositions)
                InFormChoicePill(
                  label: inFormPositionLabel(position),
                  selected: false,
                  onTap: saving ? () {} : () => onSelected(position),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The league table: place, points, points in the latest round, and the
/// distance to first place.
class InFormLeagueTable extends StatelessWidget {
  final List<InFormLeaderboardRow> rows;
  final int? currentUserId;
  final ValueChanged<InFormLeaderboardRow> onPlayerTap;

  const InFormLeagueTable({
    super.key,
    required this.rows,
    required this.currentUserId,
    required this.onPlayerTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final names = [for (final row in rows) row.userName];

    return KopaCard(
      padding: const EdgeInsets.only(bottom: 4),
      clip: true,
      child: Column(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.track)),
            ),
            child: Row(
              spacing: Spacing.sm,
              children: [
                Expanded(
                  child: Text(
                    l10n.inFormColumnPlayer,
                    style: context.text(14, weight: FontWeight.w600),
                  ),
                ),
                // Explains the two small numbers under each total.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .55,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 10,
                    children: [
                      Text(
                        '+ ${l10n.inFormLegendLatest}',
                        style: context.text(
                          14,
                          weight: FontWeight.w600,
                          color: colors.successForeground,
                        ),
                      ),
                      Text(
                        '− ${l10n.inFormLegendToFirst}',
                        style: context.text(
                          14,
                          weight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final row in rows)
            _LeagueTableRow(
              row: row,
              name: row.userId == currentUserId
                  ? l10n.statisticsYou
                  : shortNameAmong(row.userName, names),
              isCurrentUser: row.userId == currentUserId,
              onTap: () => onPlayerTap(row),
            ),
        ],
      ),
    );
  }
}

class _LeagueTableRow extends StatelessWidget {
  final InFormLeaderboardRow row;
  final String name;
  final bool isCurrentUser;
  final VoidCallback onTap;

  const _LeagueTableRow({
    required this.row,
    required this.name,
    required this.isCurrentUser,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (background, foreground) = switch (row.rank) {
      1 => (colors.grass, colors.white),
      2 => (colors.infoForeground, colors.white),
      3 => (colors.sunset, colors.dirt),
      _ => (isCurrentUser ? colors.surface : colors.background, colors.dirt),
    };
    final latestColor = row.latestRound > 0
        ? colors.successForeground
        : (row.latestRound < 0 ? colors.errorForeground : colors.textSecondary);

    return Semantics(
      button: true,
      label: AppLocalizations.of(context)!
          .inFormRowLabel(name, row.rank, inFormNumber(row.total)),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isCurrentUser ? colors.tintGreen : colors.surface,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 62),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              spacing: Spacing.itemGap,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration:
                      BoxDecoration(color: background, shape: BoxShape.circle),
                  child: Text(
                    '${row.rank}',
                    textScaler: TextScaler.noScaling,
                    style: context.text(
                      16,
                      weight: FontWeight.w800,
                      height: 1,
                      color: foreground,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text(16, weight: FontWeight.w700),
                      ),
                      if (row.position != null)
                        Text(
                          inFormPositionLabel(row.position),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text(
                            14,
                            height: 1.35,
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      inFormNumber(row.total),
                      key: ValueKey('in-form-total-${row.userId}'),
                      style: context.text(
                        20,
                        weight: FontWeight.w800,
                        height: 1.2,
                        spacing: -.4,
                      ),
                    ),
                    Text.rich(
                      key: ValueKey('in-form-detail-${row.userId}'),
                      TextSpan(children: [
                        TextSpan(
                          text: inFormSigned(row.latestRound),
                          style: TextStyle(
                            color: latestColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (row.rank != 1 && row.pointsToFirst > 0)
                          TextSpan(
                            text: '  −${inFormNumber(row.pointsToFirst)}',
                          ),
                      ]),
                      style: context.text(
                        14,
                        height: 1.35,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
