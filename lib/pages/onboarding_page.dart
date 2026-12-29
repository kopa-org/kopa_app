import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:kopa/component/adaptive/platform.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/component/team_logo_design_editor.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/pages/start/start_controls.dart';
import 'package:kopa/pages/start/start_dbu_import.dart';
import 'package:kopa/pages/start/start_position.dart';
import 'package:kopa/pages/start/start_scaffold.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/pages/start/start_step.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:share_plus/share_plus.dart';

/// From a new account to a team.
///
/// Create: choose, team, logo, position, share. Join: choose, search,
/// position, waiting, joined. An invitation link: position, joined.
class OnboardingPage extends StatefulWidget {
  final Future<UserDetails> Function(String position)? updatePosition;

  /// The team's matches, for the first one on the welcome screen.
  final Future<List<MatchDetails>> Function()? loadMatches;

  const OnboardingPage({super.key, this.updatePosition, this.loadMatches});

  /// How often the waiting screen asks whether the leader has answered.
  static const checkEvery = Duration(seconds: 15);

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with WidgetsBindingObserver {
  final _teamNameController = TextEditingController();
  final _searchController = TextEditingController();

  StartStep _step = StartStep.choose;
  bool _creating = false;
  StartPosition? _position;
  bool _busy = false;

  // Creating a team.
  bool _elevenAside = true;
  TeamLogoDesign _logo = TeamLogoDesign.defaultDesign;
  Map<String, dynamic>? _dbuData;
  int? _createdTeamId;
  String? _createdTeamTitle;
  Uri? _inviteUri;

  // Joining one.
  Map<String, dynamic>? _team;
  Timer? _pickTimer;
  Timer? _checkTimer;
  Future<void>? _checking;

  /// The server says a request is waiting, but its details are not here yet.
  bool _restoring = false;

  // On the team: nothing the cubit reports can lead away from here.
  bool _joined = false;
  MatchDetails? _nextMatch;
  bool _matchesLoaded = false;

  UserDetails? get _user => context.read<AuthCubit>().state.user;
  OnboardingCubit get _onboarding => context.read<OnboardingCubit>();

  bool _isInvited(OnboardingState state) =>
      state.inviteToken != null && state.teamId != null;

  bool _isWaiting(OnboardingState state) =>
      _restoring ||
      state.status == OnboardingStatus.waitingApproval ||
      state.pendingJoinRequestId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = _onboarding.state;
    _applyState(state);
    final userState = _user?.onboardingState;
    if (userState?.isWaitingApproval == true && !_isWaiting(state)) {
      _restoring = true;
      final request = userState?.joinRequest;
      if (request != null) {
        _team = {
          'id': request.teamId,
          'title': request.teamTitle ?? '',
          'leader_name': request.leaderName,
        };
      }
      WidgetsBinding.instance
          .addPostFrameCallback((_) => unawaited(_checkRequest()));
    }
    _checkTimer = Timer.periodic(
      OnboardingPage.checkEvery,
      (_) => unawaited(_checkRequest()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_checkRequest());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pickTimer?.cancel();
    _checkTimer?.cancel();
    _teamNameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Follows an invitation link or a waiting request, which can arrive while
  /// the page is open.
  void _applyState(OnboardingState state) {
    if (_joined || state.teamId == null) return;
    final waiting = state.status == OnboardingStatus.waitingApproval;
    if (!_isInvited(state) && !waiting) return;
    if (_isInvited(state)) {
      _creating = false;
      _step = StartStep.position;
    }
    if (waiting) _restoring = false;
    _team = {
      'id': state.teamId,
      'title': state.teamTitle ?? _team?['title'] ?? '',
      'player_count': state.teamPlayerCount ?? _team?['player_count'] ?? 7,
      'leader_name': state.teamLeaderName ?? _team?['leader_name'],
    };
  }

  /// Asks whether the leader has answered. Keeps waiting while there is no
  /// connection.
  Future<void> _checkRequest() {
    final running = _checking;
    if (running != null) return running;
    if (!mounted ||
        _busy ||
        _joined ||
        !_isWaiting(_onboarding.state) ||
        ModalRoute.of(context)?.isCurrent == false) {
      return Future.value();
    }
    return _checking = _askForAnswer().whenComplete(() => _checking = null);
  }

  Future<void> _askForAnswer() async {
    final onboarding = _onboarding;
    final auth = context.read<AuthCubit>();
    final pending = await onboarding.restorePendingJoinRequest();
    if (!mounted || pending || onboarding.state.errorMessage != null) return;

    // The request is gone: we are on the team, or the leader said no.
    await auth.init();
    if (!mounted) return;
    final user = auth.state.user;
    if (user == null) return;
    final joined = user.teamDetails != null;
    if (joined) {
      _welcome();
    } else {
      _backToSearch();
    }
    onboarding.settleJoinRequest(joined: joined);
    if (!joined) {
      AppMessenger.of(context)
          .show(AppLocalizations.of(context)!.startRequestGone);
    }
  }

  void _backToSearch() {
    _searchController.clear();
    setState(() {
      _restoring = false;
      _creating = false;
      _team = null;
      _position = null;
      _step = StartStep.search;
    });
  }

  /// Shows the welcome and finds the first match to look forward to.
  void _welcome() {
    setState(() {
      _joined = true;
      _restoring = false;
    });
    unawaited(_loadNextMatch());
  }

  Future<void> _loadNextMatch() async {
    MatchDetails? next;
    try {
      final load = widget.loadMatches ??
          () => MatchRepository.getMatchSummaries(forceRefresh: true);
      final now = DateTime.now();
      for (final match in await load()) {
        if (!match.isMatch || match.date.isBefore(now)) continue;
        if (next == null || match.date.isBefore(next.date)) next = match;
      }
    } catch (error) {
      debugPrint('Loading the first match failed: $error');
    }
    if (!mounted) return;
    setState(() {
      _nextMatch = next;
      _matchesLoaded = true;
    });
  }

  Future<void> _openDbu() async {
    final data = await importTeamFromDbu(context);
    if (data == null || !mounted) return;
    final name = suggestedDbuTeamName(data);
    setState(() {
      _dbuData = data;
      if (name.isNotEmpty) _teamNameController.text = name;
    });
  }

  void _pickTeam(Map<String, dynamic> team) {
    FocusManager.instance.primaryFocus?.unfocus();
    _pickTimer?.cancel();
    setState(() {
      if (_team?['id'] != team['id']) _position = null;
      _team = team;
    });
    // Leave time to see the team's badge on the shirt.
    _pickTimer = Timer(
      StartStage.motion(context, 1150),
      () {
        if (mounted && _step == StartStep.search) {
          setState(() => _step = StartStep.position);
        }
      },
    );
  }

  /// The button under the pitch: saves the position, then creates the team,
  /// asks to join it or uses the invitation.
  Future<void> _confirmPosition() async {
    final position = _position;
    if (position == null || _busy) return;
    final l10n = AppLocalizations.of(context)!;
    final onboarding = _onboarding;
    final auth = context.read<AuthCubit>();
    setState(() => _busy = true);
    try {
      try {
        final update = widget.updatePosition ?? UsersRepository.updatePosition;
        auth.updateUser(await update(position.value));
      } catch (_) {
        if (!mounted) return;
        AppMessenger.of(context).show(
          l10n.uiCouldNotSaveThePositionTry,
          tone: AppMessageTone.error,
        );
        return;
      }
      if (!mounted) return;

      if (_creating) {
        await _createTeam();
      } else if (onboarding.state.inviteToken != null) {
        if (!await onboarding.joinTeamWithToken()) return;
        // The router keeps this page while the cubit knows the team.
        await auth.init();
        if (mounted) _welcome();
      } else if (_team case final team?) {
        await onboarding.requestToJoinTeam(
          team['id'] as int,
          teamName: team['title']?.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Creates the team and its invitation link. A second try, after an error
  /// or a step back, reuses the team that was made.
  Future<void> _createTeam() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    final onboarding = _onboarding;
    final title = _teamNameController.text.trim();
    var teamId = _createdTeamId;

    if (teamId == null) {
      final created = await onboarding.createTeam(
        title: title,
        playerCount: _elevenAside ? 11 : 7,
        logoDesign: _logo,
        dbuContext: _dbuData,
        standings: (_dbuData?['standings'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>(),
      );
      if (!created || !mounted) return;
      teamId = onboarding.state.teamId;
      if (teamId == null) {
        messenger.show(l10n.onboardingFailure, tone: AppMessageTone.error);
        return;
      }
      _createdTeamId = teamId;
      _createdTeamTitle = onboarding.state.teamTitle ?? title;
    } else {
      final updated = await onboarding.updateTeamLogo(
        teamId: teamId,
        logoDesign: _logo,
      );
      if (!updated || !mounted) return;
    }

    final token = await onboarding.fetchTeamJoinToken(teamId);
    if (!mounted) return;
    if (token == null) {
      messenger.show(
        l10n.uiCouldNotFetchTheInviteLink,
        tone: AppMessageTone.error,
      );
      return;
    }
    setState(() {
      _inviteUri = Uri.https('kopa.dk', '/join', {
        'team_token': token,
        'team_id': '$teamId',
        'team_title': _createdTeamTitle ?? title,
      });
      _step = StartStep.share;
    });
  }

  Future<void> _shareInvite(BuildContext buttonContext) async {
    final uri = _inviteUri;
    if (uri == null) return;
    final result = await SharePlus.instance.share(
      ShareParams(
        text: AppLocalizations.of(context)!
            .uiJoinOnKopa(_createdTeamTitle ?? '', uri),
        sharePositionOrigin: shareOriginOf(buttonContext),
      ),
    );
    AppAnalytics.logEvent('team_invite_shared', parameters: {
      'source': 'onboarding',
      'status': result.status.name,
    });
  }

  Future<void> _cancelRequest() async {
    if (_busy) return;
    final onboarding = _onboarding;
    final auth = context.read<AuthCubit>();
    setState(() => _busy = true);
    try {
      // An answer on its way must not bring the request back.
      await _checking;
      if (!mounted || _joined) return;
      await onboarding.cancelPendingJoinRequest();
      if (!mounted || onboarding.state.pendingJoinRequestId != null) return;
      _backToSearch();
      // The user still says "waiting", which locks the router to this page.
      if (auth.state.user?.onboardingState?.isWaitingApproval == true) {
        await auth.init();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _goToTeam() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final onboarding = _onboarding;
      // After an invitation or approval the team is already loaded.
      if (!_joined) await context.read<AuthCubit>().init();
      if (!mounted) return;
      onboarding.clearOnboarding();
      context.go(AppRouter.home);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (_busy) return;
    final state = _onboarding.state;
    if (_joined) {
      unawaited(_goToTeam());
      return;
    }
    if (_isWaiting(state)) {
      unawaited(_leave());
      return;
    }
    final previous = switch (_step) {
      StartStep.position when _isInvited(state) => null,
      StartStep.position => _creating ? StartStep.logo : StartStep.search,
      StartStep.share => StartStep.position,
      StartStep.logo => StartStep.team,
      StartStep.team || StartStep.search => StartStep.choose,
      _ => null,
    };
    if (previous == null) {
      unawaited(_leave());
      return;
    }
    _pickTimer?.cancel();
    setState(() {
      // The badge comes off again when another team can be chosen.
      if (previous == StartStep.search) _team = null;
      _step = previous;
    });
  }

  /// Logs out; there is nothing to use in the app without a team.
  Future<void> _leave() async {
    if (_busy || _onboarding.state.status == OnboardingStatus.loading) return;
    final onboarding = _onboarding;
    setState(() => _busy = true);
    await context.read<AuthCubit>().logout();
    onboarding.clearOnboarding();
    if (mounted) context.go(AppRouter.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: BlocConsumer<OnboardingCubit, OnboardingState>(
        listener: (context, state) {
          setState(() => _applyState(state));
          if (state.status == OnboardingStatus.failure &&
              state.errorMessage != null &&
              ModalRoute.of(context)?.isCurrent != false) {
            AppMessenger.of(context)
                .show(state.errorMessage!, tone: AppMessageTone.error);
          }
        },
        builder: (context, state) {
          final name = context
              .select((AuthCubit auth) => auth.state.user?.name ?? '')
              .trim();
          final savedPosition = context
              .select((AuthCubit auth) => auth.state.user?.position?.trim());
          final step = _joined
              ? StartStep.joined
              : _isWaiting(state)
                  ? StartStep.waiting
                  : _step;
          final colored = switch (step) {
            StartStep.position => _position?.value,
            StartStep.waiting ||
            StartStep.joined ||
            StartStep.share =>
              _position?.value ?? savedPosition,
            _ => null,
          };
          final shirt = StartShirt(name: name, position: colored);

          return switch (step) {
            StartStep.search => _search(l10n, state, name),
            StartStep.team => _teamName(l10n, name),
            StartStep.logo => _teamLogo(l10n, name),
            StartStep.position => _choosePosition(l10n, state, shirt),
            StartStep.share => _share(l10n, shirt),
            StartStep.waiting => _waiting(l10n, shirt),
            StartStep.joined => _welcomed(l10n, shirt, name),
            _ => _choose(l10n, shirt),
          };
        },
      ),
    );
  }

  Widget _choose(AppLocalizations l10n, StartShirt shirt) {
    return StartScaffold(
      step: StartStep.choose,
      shirt: shirt,
      title: l10n.startChooseTitle,
      progress: _creating ? .42 : .55,
      onBack: _back,
      backLabel: l10n.onboardingExit,
      actions: const [_LinkHint()],
      children: [
        Column(
          spacing: 10,
          children: [
            StartCard(
              key: const ValueKey('onboarding-join-team'),
              large: true,
              title: l10n.onboardingJoinTeamCardTitle,
              text: l10n.onboardingJoinTeamCardBody,
              onTap: () => setState(() {
                _creating = false;
                _team = null;
                _step = StartStep.search;
              }),
            ),
            StartCard(
              key: const ValueKey('onboarding-create-team'),
              large: true,
              title: l10n.onboardingCreateTeamCardTitle,
              text: l10n.onboardingCreateTeamCardBody,
              onTap: () => setState(() {
                _creating = true;
                _step = StartStep.team;
              }),
            ),
          ],
        ),
      ],
    );
  }

  Widget _search(AppLocalizations l10n, OnboardingState state, String name) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final picked = _team;
    final searching = state.status == OnboardingStatus.loading;
    final nothing = !searching &&
        state.status != OnboardingStatus.failure &&
        _searchController.text.trim().length >= 2 &&
        state.searchResults.isEmpty;

    return StartScaffold(
      step: StartStep.search,
      shirt: StartShirt(
        name: name,
        team: picked?['title']?.toString(),
        teamId: picked?['id'] as int?,
      ),
      title: l10n.startSearchTitle,
      progress: .70,
      onBack: _back,
      children: [
        StartField(
          key: const ValueKey('onboarding-team-search'),
          label: l10n.startSearchHint,
          hideLabel: true,
          controller: _searchController,
          hint: l10n.startSearchHint,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          prefix: KopaIcon(
            KopaIcons.search,
            size: 22,
            color: colors.textSecondary,
          ),
          suffix: searching ? const AppSpinner(radius: 9) : null,
          onChanged: _onboarding.searchTeams,
        ),
        if (nothing)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Text(
              l10n.onboardingNoResults,
              style: styles.body.copyWith(
                height: 1.45,
                letterSpacing: 0,
                color: colors.textSecondary,
              ),
            ),
          )
        else if (state.searchResults.isNotEmpty)
          Column(
            spacing: 8,
            children: [
              for (final team in state.searchResults)
                _TeamResult(
                  team: team,
                  selected: picked?['id'] == team['id'],
                  onTap: () => _pickTeam(team),
                ),
            ],
          ),
      ],
    );
  }

  Widget _teamName(AppLocalizations l10n, String name) {
    final title = _teamNameController.text.trim();
    void next() {
      if (title.isNotEmpty) setState(() => _step = StartStep.logo);
    }

    final imported = _dbuData != null;
    return StartScaffold(
      step: StartStep.team,
      shirt: StartShirt(name: name, team: title, teamDesign: _logo),
      title: l10n.startTeamTitle,
      progress: .56,
      onBack: _back,
      actions: [
        StartButton(
          label: l10n.onboardingContinue,
          onPressed: title.isEmpty ? null : next,
        ),
      ],
      children: [
        StartField(
          key: const ValueKey('onboarding-team-name'),
          label: l10n.onboardingTeamName,
          controller: _teamNameController,
          hint: l10n.startTeamHint,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.organizationName],
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => next(),
        ),
        StartCard(
          key: const ValueKey('onboarding-dbu'),
          leading: const KopaIcon(KopaIcons.globe, size: 26),
          title: imported ? l10n.uiDbuConnected : l10n.startDbuTitle,
          text: imported ? l10n.uiTeamDataHasBeenImported : l10n.startDbuText,
          trailing: imported
              ? KopaIcon(
                  KopaIcons.check,
                  size: 24,
                  strokeWidth: 3,
                  color: AppColors.of(context).grass,
                )
              : const KopaIcon(KopaIcons.chevronRight, size: 20),
          onTap: _openDbu,
        ),
        _FormatToggle(
          elevenAside: _elevenAside,
          onChanged: (value) => setState(() {
            _elevenAside = value;
            _position = null;
          }),
        ),
      ],
    );
  }

  Widget _teamLogo(AppLocalizations l10n, String name) {
    return StartScaffold(
      step: StartStep.logo,
      shirt: StartShirt(
        name: name,
        team: _teamNameController.text.trim(),
        teamDesign: _logo,
      ),
      title: l10n.startLogoTitle,
      progress: .70,
      onBack: _back,
      actions: [
        StartButton(
          label: l10n.onboardingContinue,
          onPressed: () => setState(() => _step = StartStep.position),
        ),
      ],
      children: [
        TeamLogoDesignEditor(
          keyPrefix: 'onboarding-logo',
          design: _logo,
          onChanged: (design) => setState(() => _logo = design),
        ),
      ],
    );
  }

  Widget _choosePosition(
    AppLocalizations l10n,
    OnboardingState state,
    StartShirt shirt,
  ) {
    final invited = _isInvited(state) || state.inviteToken != null;
    return StartScaffold(
      step: StartStep.position,
      shirt: shirt,
      title: l10n.startPositionTitle,
      progress: _creating ? .85 : .88,
      onBack: _back,
      backLabel: invited ? l10n.onboardingExit : null,
      actions: [
        StartButton(
          label: _creating
              ? l10n.startCreateTeam
              : invited
                  ? l10n.startEnterTeam
                  : l10n.startSendRequest,
          loading: _busy,
          onPressed: _position == null ? null : _confirmPosition,
        ),
      ],
      children: [
        StartPitch(
          // A team that exists has already chosen its format.
          elevenAside: _creating ? _elevenAside : _team?['player_count'] == 11,
          selected: _position,
          onChanged: (position) {
            if (!_busy) setState(() => _position = position);
          },
        ),
      ],
    );
  }

  Widget _share(AppLocalizations l10n, StartShirt shirt) {
    return StartScaffold(
      step: StartStep.share,
      shirt: shirt,
      title: l10n.startShareTitle,
      text: l10n.startShareText(_createdTeamTitle ?? ''),
      actions: [
        Builder(
          builder: (buttonContext) => StartButton(
            label: l10n.uiShareLink,
            icon: KopaIcons.share,
            onPressed: () => _shareInvite(buttonContext),
          ),
        ),
        StartButton(
          label: l10n.uiContinueToKopa,
          kind: StartButtonKind.secondary,
          loading: _busy,
          onPressed: _goToTeam,
        ),
      ],
    );
  }

  Widget _waiting(AppLocalizations l10n, StartShirt shirt) {
    final team = _team?['title']?.toString() ?? '';
    final leader = _team?['leader_name']?.toString().trim() ?? '';
    return StartScaffold(
      step: StartStep.waiting,
      shirt: shirt,
      title: l10n.startWaitTitle,
      text: leader.isEmpty
          ? l10n.startWaitTextTeam(team)
          : l10n.startWaitText(firstNameOf(leader), team),
      actions: [
        StartButton(
          label: l10n.startUndoRequest,
          kind: StartButtonKind.secondary,
          loading: _busy,
          onPressed: _restoring ? null : _cancelRequest,
        ),
        StartButton(
          label: l10n.uiLogOut,
          kind: StartButtonKind.plain,
          onPressed: _busy ? null : _leave,
        ),
      ],
    );
  }

  Widget _welcomed(AppLocalizations l10n, StartShirt shirt, String name) {
    final match = _nextMatch;
    final ownTeam = _user?.teamDetails?.title;
    final String text;
    if (match != null) {
      final day = DateHelper.getUpcomingDay(match.date);
      final opponent = match.opponentName(ownTeam) ?? '';
      text = match.meetingTime != null
          ? l10n.startFirstMatch(
              day,
              opponent,
              DateHelper.getFormattedTime(match.meetingTime),
            )
          : l10n.startFirstMatchKickOff(
              day,
              opponent,
              DateHelper.getFormattedTime(match.date),
            );
    } else {
      text = _matchesLoaded ? l10n.startNoMatchYet : '';
    }
    return StartScaffold(
      step: StartStep.joined,
      shirt: shirt,
      title: l10n.startJoinedTitle(firstNameOf(name)),
      text: text,
      actions: [
        StartButton(
          label: l10n.startGoToTeam,
          loading: _busy,
          onPressed: _goToTeam,
        ),
      ],
    );
  }
}

/// At the bottom of the choice: the third way in.
class _LinkHint extends StatelessWidget {
  const _LinkHint();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        KopaIcon(KopaIcons.link, size: 20, color: colors.textSecondary),
        Expanded(
          child: Text(
            AppLocalizations.of(context)!.onboardingInviteLinkHint,
            style: styles.body.copyWith(
              fontSize: 14,
              height: 1.45,
              letterSpacing: 0,
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamResult extends StatelessWidget {
  final Map<String, dynamic> team;
  final bool selected;
  final VoidCallback onTap;

  const _TeamResult({
    required this.team,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final id = team['id'] as int;
    final title = team['title']?.toString() ?? '';
    final leader = team['leader_name']?.toString().trim() ?? '';
    final members = team['member_count'];
    return StartCard(
      key: ValueKey('team-result-$id'),
      titleSize: 18,
      selected: selected,
      leading: ExcludeSemantics(
        child: TeamAvatar(teamName: title, teamId: id),
      ),
      title: title,
      text: [
        if (leader.isNotEmpty) l10n.startTeamLeaderName(firstNameOf(leader)),
        if (members is int && members > 0) l10n.startTeamPlayers(members),
      ].join(', '),
      trailing: selected
          ? KopaIcon(
              KopaIcons.check,
              size: 26,
              strokeWidth: 3,
              color: AppColors.of(context).grass,
            )
          : null,
      onTap: onTap,
    );
  }
}

/// 7 or 11 players: the server needs it to create the team.
class _FormatToggle extends StatelessWidget {
  final bool elevenAside;
  final ValueChanged<bool> onChanged;

  const _FormatToggle({required this.elevenAside, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final label = styles.bodyBold.copyWith(
      fontSize: 14,
      height: 1.2,
      letterSpacing: 0,
      fontWeight: FontWeight.w700,
      color: colors.dirt,
    );

    Widget option(String text, bool value) {
      final selected = value == elevenAside;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: text,
          onTap: () => onChanged(value),
          excludeSemantics: true,
          child: GestureDetector(
            key: ValueKey('onboarding-formation-option-$text'),
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(value),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(24),
              ),
              foregroundDecoration: selected
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.dirt, width: 3),
                    )
                  : null,
              child: Text(text, style: label.copyWith(fontSize: 16)),
            ),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('onboarding-formation-toggle'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(l10n.startTeamFormat, style: label),
        ),
        Row(
          spacing: 8,
          children: [
            option(l10n.ui11ASide, true),
            option(l10n.ui7ASide, false),
          ],
        ),
      ],
    );
  }
}
