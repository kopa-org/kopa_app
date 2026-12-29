import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/page/match/after_match/after_match_cubit.dart';
import 'package:kopa/page/match/after_match/after_match_state.dart';
import 'package:kopa/page/match/after_match/entrance.dart';
import 'package:kopa/page/match/after_match/finish_step.dart';
import 'package:kopa/page/match/after_match/goals_step.dart';
import 'package:kopa/page/match/after_match/score_step.dart';
import 'package:kopa/page/match/after_match/vote_step.dart';
import 'package:kopa/page/team_fines/give_fines_page.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// After the match: the score, who scored, who set it up, the player of the
/// match, and the result to finish on. See [AfterMatchCubit] for what is
/// saved when. Pops with the score when anything was saved, else null.
class AfterMatchPage extends StatelessWidget {
  final String? homeTeam;
  final String? awayTeam;

  const AfterMatchPage({
    super.key,
    required this.homeTeam,
    required this.awayTeam,
  });

  Future<void> _close(BuildContext context) async {
    final cubit = context.read<AfterMatchCubit>();
    final navigator = Navigator.of(context);
    if (cubit.state.hasUnsavedWork) {
      final l10n = AppLocalizations.of(context)!;
      final leave = await showAdaptiveDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog.adaptive(
          title: Text(l10n.afterMatchLeaveTitle),
          content: Text(l10n.afterMatchLeaveBody),
          actions: [
            AppDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.afterMatchStay),
            ),
            AppDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.afterMatchLeave),
            ),
          ],
        ),
      );
      if (leave != true || !navigator.mounted) return;
    }
    navigator.pop(cubit.result);
  }

  String? _errorText(AppLocalizations l10n, AfterMatchError? error) =>
      switch (error) {
        null => null,
        AfterMatchError.score => l10n.matchScoreSaveFailed,
        AfterMatchError.players => l10n.afterMatchPlayersFailed,
        AfterMatchError.goals => l10n.afterMatchGoalsFailed,
        AfterMatchError.goalsFromOthers => l10n.afterMatchGoalsFromOthers,
        AfterMatchError.vote => l10n.afterMatchVoteFailed,
        AfterMatchError.voteFromOthers => l10n.afterMatchVoteFromOthers,
      };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AfterMatchCubit>();
    return BlocConsumer<AfterMatchCubit, AfterMatchState>(
      listenWhen: (before, after) => !before.done && after.done,
      listener: (context, _) => Navigator.of(context).pop(cubit.result),
      builder: (context, state) => PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || state.busy) return;
          state.step == AfterMatchStep.score ? _close(context) : cubit.back();
        },
        child: Scaffold(
          backgroundColor: AppColors.of(context).background,
          body: SafeArea(
            minimum: const EdgeInsets.only(top: 12, bottom: 24),
            child: Column(
              children: [
                _TopBar(
                  state: state,
                  showsProgress: cubit.match != null,
                  onClose: () => _close(context),
                  onBack: cubit.back,
                ),
                Expanded(
                  child: Entrance(
                    key: ValueKey(state.step),
                    offset: state.step == AfterMatchStep.finish
                        ? Offset.zero
                        : Offset(state.forward ? 36 : -36, 0),
                    child: _step(context, state, cubit),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(
    BuildContext context,
    AfterMatchState state,
    AfterMatchCubit cubit,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final error = _errorText(l10n, state.error);
    final match = cubit.match;
    final user = cubit.user;
    final logo = match == null ? null : user?.teamDetails?.logoDesign;
    final home = _nameOr(homeTeam, l10n.matchScoreHome);
    final away = _nameOr(awayTeam, l10n.matchScoreAway);

    switch (state.step) {
      case AfterMatchStep.score:
        return ScoreStep(
          home: (
            name: home,
            goals: state.home,
            logo: state.ownIsHome ? logo : null,
          ),
          away: (
            name: away,
            goals: state.away,
            logo: state.ownIsHome ? null : logo,
          ),
          subtitle: match == null
              ? l10n.matchScoreHelp
              : l10n.afterMatchScoreMatch(
                  home,
                  away,
                  // In the middle of a sentence.
                  DateHelper.getFormattedMatchDate(match.date)
                      .replaceFirstMapped(
                    RegExp('^.'),
                    (first) => l10n.localeName == 'da'
                        ? first[0]!.toLowerCase()
                        : first[0]!,
                  ),
                ),
          busy: state.busy,
          error: error,
          onChange: cubit.changeScore,
          onSave: cubit.saveScore,
        );
      case AfterMatchStep.goals:
        return GoalsStep(state: state, cubit: cubit, error: error);
      case AfterMatchStep.vote:
        return VoteStep(state: state, cubit: cubit, error: error);
      case AfterMatchStep.finish:
        final hasFineBox =
            context.read<AppFeatureFlags?>()?.showFineBox ?? false;
        return FinishStep(
          state: state,
          opponent: state.ownIsHome ? away : home,
          onGiveFines: hasFineBox && (user?.canManageFines ?? false)
              ? () => openGiveFines(context)
              : null,
          onDone: () => _close(context),
        );
    }
  }

  static String _nameOr(String? name, String fallback) {
    final trimmed = name?.trim() ?? '';
    return trimmed.isEmpty ? fallback : trimmed;
  }
}

class _TopBar extends StatelessWidget {
  final AfterMatchState state;
  final bool showsProgress;
  final VoidCallback onClose;
  final VoidCallback onBack;

  const _TopBar({
    required this.state,
    required this.showsProgress,
    required this.onClose,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final first = state.step == AfterMatchStep.score;
    final reached = state.step.index.clamp(0, 2);
    final showsScore =
        state.step == AfterMatchStep.goals || state.step == AfterMatchStep.vote;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 12,
        children: [
          RoundIconButton(
            key: const ValueKey('after-match-leading'),
            icon: first ? KopaIcons.close : KopaIcons.chevronLeft,
            label: first
                ? MaterialLocalizations.of(context).closeButtonTooltip
                : l10n.uiBack,
            onPressed: state.busy
                ? null
                : first
                    ? onClose
                    : onBack,
          ),
          Expanded(
            child: !showsProgress
                ? const SizedBox.shrink()
                : Semantics(
                    label: l10n.afterMatchProgress(reached + 1),
                    child: Row(
                      spacing: 6,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: AnimatedContainer(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 400),
                              height: 6,
                              decoration: BoxDecoration(
                                color: i <= reached
                                    ? colors.grass
                                    : colors.disabledFill,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48),
            child: Text(
              showsScore ? '${state.home}–${state.away}' : '',
              textAlign: TextAlign.end,
              style: styles.bodyBold.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
