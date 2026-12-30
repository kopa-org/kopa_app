import 'dart:async';

import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/repository/team_dbu_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// The DBU pool a user picked by hand, with what the confirmation showed.
class DbuManualTeamSelection {
  final DbuPublicPool pool;
  final DbuPublicPoolTeam team;

  const DbuManualTeamSelection({required this.pool, required this.team});
}

/// Lets the user find their DBU team themselves when the automatic lookup
/// suggests the wrong pool or none: pick the club (prefilled from Mit DBU),
/// filter its current pools, and confirm one with its team name and leaders.
class DbuTeamSearchPage extends StatefulWidget {
  final String initialClubName;

  const DbuTeamSearchPage({super.key, this.initialClubName = ''});

  static Future<DbuManualTeamSelection?> open(
    BuildContext context, {
    String initialClubName = '',
  }) {
    return Navigator.of(context).push<DbuManualTeamSelection>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => DbuTeamSearchPage(initialClubName: initialClubName),
      ),
    );
  }

  @override
  State<DbuTeamSearchPage> createState() => _DbuTeamSearchPageState();
}

class _DbuTeamSearchPageState extends State<DbuTeamSearchPage> {
  late final TextEditingController _clubQuery =
      TextEditingController(text: widget.initialClubName);
  final TextEditingController _poolQuery = TextEditingController();
  Timer? _clubDebounce;

  List<DbuPublicClub> _clubs = const [];
  DbuPublicClub? _club;
  List<DbuPublicPool> _pools = const [];
  bool _loading = false;
  bool _failed = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialClubName.trim().isNotEmpty) {
      _searchClubs(widget.initialClubName, selectExactMatch: true);
    }
  }

  @override
  void dispose() {
    _clubDebounce?.cancel();
    _clubQuery.dispose();
    _poolQuery.dispose();
    super.dispose();
  }

  void _onClubQueryChanged(String value) {
    _clubDebounce?.cancel();
    _clubDebounce = Timer(
      const Duration(milliseconds: 400),
      () => _searchClubs(value),
    );
  }

  Future<void> _searchClubs(
    String query, {
    bool selectExactMatch = false,
  }) async {
    final trimmed = query.trim();
    final requestId = ++_requestId;
    if (trimmed.length < 2) {
      setState(() {
        _clubs = const [];
        _loading = false;
        _failed = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final clubs = await TeamDbuRepository.searchPublicClubs(trimmed);
      if (!mounted || requestId != _requestId) return;

      final exact = selectExactMatch
          ? clubs.where(
              (club) => club.name.toLowerCase() == trimmed.toLowerCase(),
            )
          : const <DbuPublicClub>[];
      if (exact.isNotEmpty) {
        await _selectClub(exact.first);
        return;
      }

      setState(() {
        _clubs = clubs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _selectClub(DbuPublicClub club) async {
    final requestId = ++_requestId;
    setState(() {
      _club = club;
      _pools = const [];
      _poolQuery.clear();
      _loading = true;
      _failed = false;
    });
    try {
      final pools = await TeamDbuRepository.getPublicClubPools(club.clubId);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _pools = pools;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _changeClub() {
    _requestId++;
    setState(() {
      _club = null;
      _pools = const [];
      _loading = false;
      _failed = false;
    });
    _searchClubs(_clubQuery.text);
  }

  void _retry() {
    final club = _club;
    if (club != null) {
      _selectClub(club);
    } else {
      _searchClubs(_clubQuery.text);
    }
  }

  /// Pools whose series and pool label contain every word typed.
  List<DbuPublicPool> get _filteredPools {
    final words = _poolQuery.text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList(growable: false);
    if (words.isEmpty) return _pools;

    return _pools.where((pool) {
      final text = '${pool.seriesName} ${pool.poolLabel}'.toLowerCase();
      return words.every(text.contains);
    }).toList(growable: false);
  }

  Future<void> _confirmPool(DbuPublicPool pool) async {
    final team = await showAdaptiveDialog<DbuPublicPoolTeam>(
      context: context,
      builder: (_) => _ConfirmPoolDialog(pool: pool),
    );
    if (!mounted || team == null) return;
    Navigator.of(context).pop(DbuManualTeamSelection(pool: pool, team: team));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    final club = _club;

    return PageScaffold(
      title: l10n.uiDbuTeamSearchTitle,
      showBackButton: true,
      backgroundColor: colors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Spacing.md,
              Spacing.sm,
              Spacing.md,
              Spacing.sm,
            ),
            child: club == null
                ? _SearchField(
                    controller: _clubQuery,
                    hint: l10n.uiDbuClubSearchHint,
                    autofocus: widget.initialClubName.isEmpty,
                    onChanged: _onClubQueryChanged,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SelectedClub(
                        name: club.name,
                        onChange: _changeClub,
                      ),
                      const SizedBox(height: Spacing.sm),
                      _SearchField(
                        controller: _poolQuery,
                        hint: l10n.uiDbuPoolFilterHint,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
          ),
          Expanded(child: _buildResults(context, club)),
        ],
      ),
    );
  }

  Widget _buildResults(BuildContext context, DbuPublicClub? club) {
    final l10n = AppLocalizations.of(context)!;

    if (_loading) {
      return const LoadingIndicator();
    }
    if (_failed) {
      return _Message(
        text: l10n.uiDbuLookupFailed,
        actionLabel: l10n.uiDbuRetry,
        onAction: _retry,
      );
    }

    if (club == null) {
      if (_clubQuery.text.trim().length >= 2 && _clubs.isEmpty) {
        return _Message(text: l10n.uiDbuNoClubsFound);
      }
      return ListView.separated(
        itemCount: _clubs.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final result = _clubs[index];
          return ListTile(
            title: Text(result.name),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _selectClub(result),
          );
        },
      );
    }

    if (_pools.isEmpty) {
      return _Message(text: l10n.uiDbuClubHasNoPools(club.name));
    }

    final pools = _filteredPools;
    return ListView.separated(
      itemCount: pools.length + 1,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (index == pools.length) {
          return _Footer(
            text: pools.isEmpty
                ? '${l10n.uiDbuNoPoolsMatch}\n${l10n.uiDbuPoolSearchFooter}'
                : l10n.uiDbuPoolSearchFooter,
          );
        }

        final pool = pools[index];
        return ListTile(
          title: Text(pool.seriesName),
          subtitle: pool.poolLabel.isEmpty ? null : Text(pool.poolLabel),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _confirmPool(pool),
        );
      },
    );
  }
}

/// Loads the pool's team name and leaders, then asks before importing.
class _ConfirmPoolDialog extends StatefulWidget {
  final DbuPublicPool pool;

  const _ConfirmPoolDialog({required this.pool});

  @override
  State<_ConfirmPoolDialog> createState() => _ConfirmPoolDialogState();
}

class _ConfirmPoolDialogState extends State<_ConfirmPoolDialog> {
  late Future<DbuPublicPoolTeam> _team = _load();

  Future<DbuPublicPoolTeam> _load() => TeamDbuRepository.getPublicPoolTeam(
        dbuTeamId: widget.pool.dbuTeamId,
        dbuPoolId: widget.pool.dbuPoolId,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final colors = AppColors.of(context);
    final pool = widget.pool;

    return FutureBuilder<DbuPublicPoolTeam>(
      future: _team,
      builder: (context, snapshot) {
        final team = snapshot.data;
        final loading = snapshot.connectionState != ConnectionState.done;

        return AlertDialog.adaptive(
          title: Text(l10n.uiDbuIsThisYourTeam),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (team?.teamName != null)
                Text(team!.teamName!, style: styles.bodyBold),
              Text(
                pool.poolLabel.isEmpty
                    ? pool.seriesName
                    : '${pool.seriesName} · ${pool.poolLabel}',
                style: styles.body,
              ),
              const SizedBox(height: Spacing.sm),
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: Spacing.sm),
                  child: Center(child: AppSpinner()),
                )
              else if (snapshot.hasError)
                Text(
                  l10n.uiDbuLookupFailed,
                  style: styles.caption.copyWith(color: colors.textSecondary),
                )
              else if (team != null && team.leaderNames.isNotEmpty)
                Text(
                  l10n.uiTeamLeaderNames(team.leaderNames.join(', ')),
                  style: styles.caption.copyWith(color: colors.textSecondary),
                ),
            ],
          ),
          actions: [
            AppDialogAction(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonCancel),
            ),
            if (snapshot.hasError)
              AppDialogAction(
                onPressed: () => setState(() => _team = _load()),
                child: Text(l10n.uiDbuRetry),
              ),
            AppDialogAction(
              isPrimary: true,
              onPressed:
                  team == null ? null : () => Navigator.of(context).pop(team),
              child: Text(l10n.uiDbuImportThisTeam),
            ),
          ],
        );
      },
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool autofocus;
  final ValueChanged<String> onChanged;

  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return TextField(
      controller: controller,
      autofocus: autofocus,
      autocorrect: false,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _SelectedClub extends StatelessWidget {
  final String name;
  final VoidCallback onChange;

  const _SelectedClub({required this.name, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Row(
      children: [
        Expanded(child: Text(name, style: styles.bodyBold)),
        TextButton(
          onPressed: onChange,
          child: Text(AppLocalizations.of(context)!.uiDbuChangeClub),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Message({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final colors = AppColors.of(context);

    return Padding(
      padding: Spacing.screenPadding,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: styles.body.copyWith(color: colors.textSecondary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: Spacing.sm),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final String text;

  const _Footer({required this.text});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final colors = AppColors.of(context);

    return Padding(
      padding: Spacing.screenPadding,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: styles.caption.copyWith(color: colors.textSecondary),
      ),
    );
  }
}
