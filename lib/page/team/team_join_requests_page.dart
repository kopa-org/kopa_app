import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/current_l10n.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/repository/onboarding_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';

class TeamJoinRequestsPage extends StatefulWidget {
  const TeamJoinRequestsPage({super.key});

  @override
  State<TeamJoinRequestsPage> createState() => _TeamJoinRequestsPageState();
}

class _TeamJoinRequestsPageState extends State<TeamJoinRequestsPage> {
  final _repository = OnboardingRepository();
  final Set<int> _savingRequestIds = {};
  late Future<List<_TeamJoinRequest>> _requestsFuture;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _requestsFuture = _loadRequests();
  }

  Future<List<_TeamJoinRequest>> _loadRequests() async {
    final currentUser = context.read<AuthCubit>().state.user;
    final teamId = currentUser?.teamDetails?.id;
    if (currentUser?.canManageTeam != true || teamId == null) {
      throw Exception('Du har ikke adgang til holdanmodninger.');
    }

    final result = await _repository.listJoinRequests(teamId);
    if (result['success'] != true) {
      throw Exception(result['error'] ?? 'Kunne ikke hente anmodninger.');
    }

    return (result['join_requests'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(_TeamJoinRequest.fromJson)
        .toList();
  }

  Future<void> _refresh() async {
    setState(() {
      _errorMessage = null;
      _requestsFuture = _loadRequests();
    });
    await _requestsFuture;
  }

  Future<void> _respond(_TeamJoinRequest request, bool approve) async {
    if (_savingRequestIds.contains(request.id)) return;

    setState(() {
      _errorMessage = null;
      _savingRequestIds.add(request.id);
    });

    final result = approve
        ? await _repository.approveJoinRequest(request.id)
        : await _repository.rejectJoinRequest(request.id);

    if (!mounted) return;

    if (result['success'] == true) {
      AppAnalytics.logEvent(
        'team_join_request_resolved',
        parameters: {'decision': approve ? 'approved' : 'rejected'},
      );
      setState(() {
        _savingRequestIds.remove(request.id);
        _requestsFuture = _loadRequests();
      });
      return;
    }

    setState(() {
      _savingRequestIds.remove(request.id);
      _errorMessage = result['error'] ??
          AppLocalizations.of(context)!.uiCouldNotProcessTheRequest2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>() ?? AppColors.light;
    final styles = theme.extension<AppTextStyles>() ?? AppTextStyles.light;

    return PageScaffold(
      title: AppLocalizations.of(context)!.uiTeamRequests,
      showBackButton: true,
      backgroundColor: colors.background,
      body: SafeArea(
        child: RefreshIndicator.adaptive(
          onRefresh: _refresh,
          child: FutureBuilder<List<_TeamJoinRequest>>(
            future: _requestsFuture,
            builder: (context, snapshot) {
              final requests = snapshot.data ?? const <_TeamJoinRequest>[];

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  Spacing.md,
                  Spacing.md,
                  Spacing.md,
                  120,
                ),
                children: [
                  Text(
                    AppLocalizations.of(context)!
                        .uiAwaitingApproval(requests.length),
                    style: styles.subtitle2.copyWith(
                      color: colors.dirt,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: Spacing.sm),
                  if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      style: styles.caption1
                          .copyWith(color: colors.errorForeground),
                    ),
                    const SizedBox(height: Spacing.sm),
                  ],
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.only(top: Spacing.xl),
                      child: Center(child: AppSpinner()),
                    )
                  else if (snapshot.hasError)
                    _EmptyJoinRequests(
                      message: snapshot.error.toString().replaceFirst(
                            'Exception: ',
                            '',
                          ),
                    )
                  else if (requests.isEmpty)
                    _EmptyJoinRequests(
                      message: AppLocalizations.of(context)!
                          .uiNoPlayersAreAwaitingApproval,
                    )
                  else
                    for (final request in requests)
                      _JoinRequestRow(
                        request: request,
                        isSaving: _savingRequestIds.contains(request.id),
                        onApprove: () => _respond(request, true),
                        onReject: () => _respond(request, false),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TeamJoinRequest {
  final int id;
  final String userName;
  final bool isTeamLeader;
  final DateTime? insertedAt;

  const _TeamJoinRequest({
    required this.id,
    required this.userName,
    required this.isTeamLeader,
    required this.insertedAt,
  });

  factory _TeamJoinRequest.fromJson(Map<String, dynamic> json) {
    return _TeamJoinRequest(
      id: json['id'] as int,
      userName: json['user_name'] as String? ?? 'Ukendt spiller',
      isTeamLeader: json['is_team_leader'] == true,
      insertedAt: json['inserted_at'] == null
          ? null
          : DateHelper.parseServerTimestamp(json['inserted_at'].toString()),
    );
  }
}

class _JoinRequestRow extends StatelessWidget {
  final _TeamJoinRequest request;
  final bool isSaving;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _JoinRequestRow({
    required this.request,
    required this.isSaving,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusLarge),
      ),
      child: Row(
        children: [
          PlayerCircle.forName(request.userName, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.body3.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  request.isTeamLeader
                      ? AppLocalizations.of(context)!.onboardingTeamLeader
                      : AppLocalizations.of(context)!.onboardingPlayer,
                  style:
                      styles.caption2.copyWith(color: colors.successForeground),
                ),
                Text(
                  _requestedAtLabel(request.insertedAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.caption1.copyWith(color: colors.dirt),
                ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          if (isSaving)
            const SizedBox.square(
              dimension: 48,
              child: Center(child: AppSpinner()),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RoundIconButton(
                  icon: KopaIcons.close,
                  label:
                      AppLocalizations.of(context)!.uiReject(request.userName),
                  background: colors.errorSurface,
                  onPressed: onReject,
                ),
                const SizedBox(width: Spacing.sm),
                RoundIconButton(
                  icon: KopaIcons.check,
                  label:
                      AppLocalizations.of(context)!.uiApprove(request.userName),
                  background: colors.successSurface,
                  onPressed: onApprove,
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _requestedAtLabel(DateTime? insertedAt) {
    if (insertedAt == null) return currentL10n.uiNewRequest;
    final day = insertedAt.day.toString().padLeft(2, '0');
    final month = insertedAt.month.toString().padLeft(2, '0');
    return currentL10n.uiRequested(day, month);
  }
}

class _EmptyJoinRequests extends StatelessWidget {
  final String message;

  const _EmptyJoinRequests({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(Spacing.borderRadiusLarge),
      ),
      child: Text(
        message,
        style: styles.caption1.copyWith(color: colors.dirt),
        textAlign: TextAlign.center,
      ),
    );
  }
}
