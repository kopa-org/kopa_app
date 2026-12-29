import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_action_sheet.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/helpers/sms_composer.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/page/match/add_external_player_dialog.dart';
import 'package:kopa/page/match/match_dialogs.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/utils/crash_reporting.dart';

enum _LoanPlayerAction { sms, delete }

/// Adding, texting and removing a match's loan players.
class LoanPlayerActions {
  final MatchDetails match;
  final String? teamName;

  /// Loads the match again after a change.
  final Future<void> Function() onChanged;

  const LoanPlayerActions({
    required this.match,
    required this.teamName,
    required this.onChanged,
  });

  /// [onSaving] is told when saving starts and ends.
  Future<void> add(
    BuildContext context, {
    required ValueChanged<bool> onSaving,
  }) async {
    final draft = await showAddExternalPlayerDialog(
      context,
      addedSavedPlayerIds: {
        for (final player in match.externalPlayerDetailsList ??
            const <ExternalPlayerDetails>[])
          if (player.savedPlayerId != null) player.savedPlayerId!,
      },
    );
    if (!context.mounted || draft == null) return;

    onSaving(true);
    String? phone;
    try {
      final player = await MatchRepository.createExternalPlayer(
        match.id,
        draft.name,
        phone: draft.phone,
      );
      phone = player.phone ?? draft.phone;
      AppAnalytics.logEvent(
        'match_external_player_added',
        parameters: {'has_phone': phone != null},
      );
      await onChanged();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (context.mounted) {
        AppMessenger.of(context)
            .show(AppLocalizations.of(context)!.externalPlayerAddFailed);
      }
      return;
    } finally {
      onSaving(false);
    }

    if (context.mounted && phone != null) {
      await _offerSms(context, draft.name, phone);
    }
  }

  /// What can be done with a loan player who is already in the match.
  Future<void> open(BuildContext context, ExternalPlayerDetails player) async {
    final l10n = AppLocalizations.of(context)!;
    final phone = player.phone;
    final action = await showAppActionSheet<_LoanPlayerAction>(
      context: context,
      title: player.name,
      message: l10n.externalPlayerTag,
      cancelLabel: l10n.commonCancel,
      actions: [
        if (phone != null)
          AppSheetAction(
            key: ValueKey('sms-external-player-${player.id}'),
            value: _LoanPlayerAction.sms,
            label: l10n.externalPlayerSendSms,
            icon: CupertinoIcons.chat_bubble_text,
          ),
        AppSheetAction(
          key: ValueKey('delete-external-player-${player.id}'),
          value: _LoanPlayerAction.delete,
          label: l10n.externalPlayerDelete,
          icon: CupertinoIcons.delete,
          isDestructive: true,
        ),
      ],
    );
    if (!context.mounted) return;
    switch (action) {
      case _LoanPlayerAction.sms:
        await sendSms(context, player.name, phone!);
      case _LoanPlayerAction.delete:
        await delete(context, player.id);
      case null:
        break;
    }
  }

  Future<void> delete(BuildContext context, int id) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await confirmMatchDeletion(context, l10n.externalPlayerDelete)) {
      return;
    }
    try {
      await MatchRepository.deleteExternalPlayer(id);
      await onChanged();
    } on StateError {
      if (context.mounted) {
        await showMatchDeletionError(context, l10n.externalPlayerDeleteInUse);
      }
    } catch (_) {
      if (context.mounted) {
        await showMatchDeletionError(context, l10n.matchDeleteFailed);
      }
    }
  }

  /// Asks whether to text a loan player that they are in the match.
  Future<void> _offerSms(
    BuildContext context,
    String name,
    String phone,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final send = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: Text(l10n.externalPlayerSmsPromptTitle(firstNameOf(name))),
        content: Text(l10n.externalPlayerSmsPromptBody),
        actions: [
          AppDialogAction(
            key: const ValueKey('external-player-sms-skip'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.externalPlayerSmsSkip),
          ),
          AppDialogAction(
            key: const ValueKey('external-player-sms-send'),
            isPrimary: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.externalPlayerSmsSend),
          ),
        ],
      ),
    );
    if (send == true && context.mounted) await sendSms(context, name, phone);
  }

  /// Opens the phone's own messaging app with a message about the match.
  /// The user sends it; Kopa does not send texts itself.
  Future<void> sendSms(BuildContext context, String name, String phone) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    final opponent = match.opponentName(teamName)?.trim() ?? '';
    final team = teamName?.trim() ?? '';
    final meetingTime = match.meetingTime;
    final body = [
      l10n.externalPlayerSmsBody(
        firstNameOf(name),
        opponent.isEmpty
            ? l10n.externalPlayerSmsMatch
            : l10n.externalPlayerSmsMatchAgainst(opponent),
        DateHelper.getFormattedMatchDate(match.date).toLowerCase(),
        DateHelper.getFormattedTime(match.date),
        match.location,
      ),
      if (meetingTime != null)
        l10n.externalPlayerSmsMeeting(DateHelper.getFormattedTime(meetingTime)),
      if (team.isNotEmpty) l10n.externalPlayerSmsSignature(team),
    ].join(' ');

    AppAnalytics.logEvent('match_external_player_sms_opened');
    final opened = await openSmsComposer(phone: phone, body: body);
    if (!opened) messenger.show(l10n.externalPlayerSmsFailed);
  }
}
