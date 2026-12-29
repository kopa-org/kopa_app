import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/adaptive/app_action_sheet.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/fines/fine_close_page.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/give_fines_cubit.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/page/team_fines/fine_rows.dart';
import 'package:kopa/page/team_fines/fine_types_page.dart';
import 'package:kopa/page/team_fines/fines_given_view.dart';
import 'package:kopa/page/team_fines/give_fine_card.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';

/// Opens "Giv bøder". Only for fine managers.
Future<void> openGiveFines(BuildContext context) {
  AppAnalytics.logEvent('fine_assign_started');
  return openFinePage<void>(context, const GiveFinesPage());
}

/// Pick a fine, pick who gets it, and give them all at once.
class GiveFinesPage extends StatefulWidget {
  /// Only for tests.
  final GiveFinesCubit Function()? createCubit;

  const GiveFinesPage({super.key, this.createCubit});

  @override
  State<GiveFinesPage> createState() => _GiveFinesPageState();
}

class _GiveFinesPageState extends State<GiveFinesPage> {
  late final _cubit = (widget.createCubit?.call() ?? GiveFinesCubit())..load();
  final _scroll = ScrollController();
  final _cardKeys = <int, GlobalKey>{};

  @override
  void dispose() {
    _cubit.close();
    _scroll.dispose();
    super.dispose();
  }

  void _toggleType(int typeId) {
    _cubit.toggleType(typeId);
    if (_cubit.state.openId == typeId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show(typeId));
    }
  }

  /// Scrolls an opened card clear of the button at the bottom.
  void _show(int typeId) {
    final card = _cardKeys[typeId]?.currentContext?.findRenderObject();
    if (card == null || !_scroll.hasClients) return;
    final viewport = RenderAbstractViewport.of(card);
    final top = viewport.getOffsetToReveal(card, 0).offset;
    final end = viewport.getOffsetToReveal(card, 1).offset +
        FineClosePage.bottomClearance;
    final position = _scroll.position;
    if (position.pixels <= top && position.pixels >= end) return;
    final target = (end < top && position.pixels < end ? end : top)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _newType() async {
    await openFinePage<void>(context, const FineTypesPage(startAdding: true));
    if (mounted) await _cubit.reloadTypes();
  }

  Future<void> _give() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    final before = _cubit.state.givenCount;
    final failed = await _cubit.give();
    if (!mounted) return;
    final given = _cubit.state.givenCount - before;
    if (given > 0) {
      AppAnalytics.logEvent('fine_assigned', parameters: {'fine_count': given});
    }
    if (failed.isEmpty) return;
    messenger.show(
      given == 0
          ? l10n.fineGiveFailed
          : l10n.fineGivePartlyFailed(failed.join(', ')),
      tone: AppMessageTone.error,
    );
  }

  Future<void> _undo() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    final before = _cubit.state.givenCount;
    final undone = await _cubit.undo();
    if (!mounted) return;
    final count = before - _cubit.state.givenCount;
    if (count > 0) {
      AppAnalytics.logEvent(
        'fine_assign_undone',
        parameters: {'fine_count': count},
      );
    }
    if (!undone) {
      messenger.show(l10n.fineGiveUndoFailed, tone: AppMessageTone.error);
    }
  }

  String _matchLabel(MatchDetails match) {
    final ownTeam = context.read<AuthCubit>().state.user?.teamDetails?.title;
    final opponent = match.opponentName(ownTeam);
    final date = DateHelper.getFormattedShortWeekdayDate(match.date);
    return opponent == null || opponent.isEmpty ? date : '$opponent · $date';
  }

  Future<void> _pickMatch(GiveFinesState state) async {
    const noMatch = -1;
    final l10n = AppLocalizations.of(context)!;
    // Closing the sheet returns null and keeps the current choice.
    final picked = await showAppActionSheet<int>(
      context: context,
      title: l10n.fineAssignPickMatch,
      cancelLabel: l10n.fineBoxDeleteCancel,
      actions: [
        AppSheetAction(value: noMatch, label: l10n.fineAssignNoMatch),
        for (final match in state.matches.take(8))
          AppSheetAction(
            value: match.id,
            label: _matchLabel(match),
            isSelected: match.id == state.match?.id,
          ),
      ],
    );
    if (picked == null || !mounted) return;
    _cubit.setMatch(
      state.matches.where((match) => match.id == picked).firstOrNull,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final colors = AppColors.of(context);

    return BlocBuilder<GiveFinesCubit, GiveFinesState>(
      bloc: _cubit,
      builder: (context, state) {
        if (state.done) {
          return PopScope(
            canPop: !state.saving,
            child: PageScaffold(
              title: l10n.fineGiveTitle,
              showTopBar: false,
              useBottomSafeArea: false,
              backgroundColor: colors.background,
              body: FinesGivenView(
                state: state,
                onUndo: _undo,
                onDone: () => Navigator.of(context).pop(),
              ),
            ),
          );
        }

        final count = state.count;
        final page = FineClosePage(
          title: l10n.fineGiveTitle,
          pinTitle: true,
          controller: _scroll,
          trailing: TextButton(
            key: const ValueKey('give-fines-new-type'),
            onPressed: state.saving ? null : _newType,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              foregroundColor: colors.dirt,
            ),
            child: Text(
              l10n.fineTypeNew,
              style: styles.bodyBold.copyWith(
                fontSize: 16,
                letterSpacing: 0,
                fontWeight: FontWeight.w700,
                color: colors.dirt,
              ),
            ),
          ),
          bottom: state.status != GiveFinesStatus.ready
              ? null
              : FinePageButton(
                  key: const ValueKey('give-fines'),
                  loading: state.saving,
                  text: count > 0
                      ? l10n.fineGiveButton(
                          count,
                          l10n.amountKroner(state.total),
                        )
                      : state.openId == null
                          ? l10n.fineGivePickFine
                          : l10n.fineGivePickPlayers,
                  onPressed: count > 0 ? _give : null,
                ),
          child: switch (state.status) {
            GiveFinesStatus.loading => const LoadingIndicator(),
            GiveFinesStatus.failure => ErrorMessage(
                message: l10n.uiSomethingWentWrongPleaseTryAgain,
                onRetry: _cubit.load,
              ),
            GiveFinesStatus.ready when state.types.isEmpty =>
              FineNotice(text: l10n.fineBoxCatalogEmpty),
            GiveFinesStatus.ready => IgnorePointer(
                ignoring: state.saving,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (final type in state.types)
                      GiveFineCard(
                        key: _cardKeys.putIfAbsent(type.id, GlobalKey.new),
                        type: type,
                        squad: state.squad,
                        chosen: state.playersOf(type.id),
                        open: state.openId == type.id,
                        note: state.notes[type.id] ?? '',
                        matchLabel: state.matches.isEmpty
                            ? null
                            : state.match == null
                                ? l10n.fineAssignNoMatch
                                : _matchLabel(state.match!),
                        onTap: () => _toggleType(type.id),
                        onPlayer: (user) =>
                            _cubit.togglePlayer(type.id, user.id),
                        onNote: (note) => _cubit.setNote(type.id, note),
                        onMatch: () => _pickMatch(state),
                      ),
                  ],
                ),
              ),
          },
        );
        // Leaving halfway would give some of the fines and not the rest.
        return PopScope(canPop: !state.saving, child: page);
      },
    );
  }
}
