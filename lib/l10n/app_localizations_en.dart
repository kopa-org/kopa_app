// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get onboardingCreateTeamCardTitle => 'No, create a new one';

  @override
  String get onboardingCreateTeamCardBody =>
      'You become team leader and invite the players.';

  @override
  String get onboardingJoinTeamCardTitle => 'Yes, find my team';

  @override
  String get onboardingJoinTeamCardBody => 'The team leader lets you in.';

  @override
  String get onboardingInviteLinkHint =>
      'Got an invite link? Open it to go straight to the team.';

  @override
  String get onboardingPlayer => 'Player';

  @override
  String get onboardingTeamLeader => 'Team leader';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Forgot password';

  @override
  String get forgotPasswordInstructions =>
      'Enter your email address and we’ll send you a code to reset your password.';

  @override
  String get forgotPasswordCodeInstructions =>
      'Enter the 6-digit code we sent to your email.';

  @override
  String get forgotPasswordEmail => 'Email';

  @override
  String get forgotPasswordEmailRequired => 'Enter your email address.';

  @override
  String get forgotPasswordEmailInvalid => 'Enter a valid email address.';

  @override
  String get forgotPasswordCode => '6-digit code';

  @override
  String get forgotPasswordCodeLength => 'The code must contain 6 digits.';

  @override
  String get forgotPasswordResend => 'Send the code again';

  @override
  String get forgotPasswordVerify => 'Verify code';

  @override
  String get forgotPasswordSendCode => 'Send code';

  @override
  String get resetCodeSent =>
      'If the account exists, we’ve sent a code. Check your inbox.';

  @override
  String get resetRequestFailed =>
      'We couldn’t send the code right now. Please try again.';

  @override
  String get resetCodeInvalid =>
      'The code is invalid or has expired. Please try again.';

  @override
  String get resetPasswordTitle => 'Choose a new password';

  @override
  String get resetPasswordNewPassword => 'New password';

  @override
  String get resetPasswordConfirm => 'Confirm password';

  @override
  String get resetPasswordMinimumLength =>
      'The password must be at least 8 characters.';

  @override
  String get resetPasswordMismatch => 'The passwords do not match.';

  @override
  String get resetPasswordSave => 'Save password';

  @override
  String get resetPasswordFailed =>
      'We couldn’t change the password. The code may have expired. Please try again.';

  @override
  String get homeAttendanceGoing => 'You\'re going';

  @override
  String get homeAttendanceDeclined => 'Not going';

  @override
  String get homeAttendanceYes => 'Yes, I\'m coming';

  @override
  String get homeAttendanceNo => 'No';

  @override
  String get homeAttendanceChange => 'Change your response';

  @override
  String get matchDetailsDecisionTitle => 'Decision';

  @override
  String get matchDetailsDecisionPending =>
      'You are signed up, but your selection is still pending.';

  @override
  String get matchDetailsRsvpRegistered => 'Registered';

  @override
  String get matchDetailsRsvpDeclineAction => 'Cancel attendance';

  @override
  String get matchDetailsRsvpDeclined => 'Not registered';

  @override
  String get teamRsvpSelectionModeLabel => 'Signup method';

  @override
  String get teamRsvpSelectionModeDescription =>
      'Choose whether players are automatically included or the team leader selects from the players who sign up.';

  @override
  String get teamRsvpFirstComeOption => 'First come, first served';

  @override
  String get teamRsvpLeaderOption => 'Team leader selects';

  @override
  String get teamRsvpSelectionSave => 'Save signup method';

  @override
  String get teamRsvpSelectionSaving => 'Saving signup method...';

  @override
  String get teamRsvpSelectionSaved => 'Signup method saved.';

  @override
  String get teamSettingsOwnerOnly =>
      'Only a team owner or admin can change team settings.';

  @override
  String get matchScoreHome => 'Home';

  @override
  String get matchScoreAway => 'Away';

  @override
  String get matchScoreHelp => 'Enter the final score for each team.';

  @override
  String get matchScoreSaveFailed =>
      'Could not save the result. Please try again.';

  @override
  String get onboardingTitle => 'Join Kopa';

  @override
  String get onboardingTeamName => 'Team name';

  @override
  String get onboardingManual => 'Manual';

  @override
  String get onboardingDbu => 'DBU';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingCreate => 'Create';

  @override
  String get onboardingRequestJoin => 'Request to join';

  @override
  String get onboardingWaitingTitle => 'Waiting for approval';

  @override
  String get onboardingWaitingBody =>
      'Your request has been sent to the team admins.';

  @override
  String get onboardingCancel => 'Cancel';

  @override
  String get onboardingPlayers => 'Players';

  @override
  String get onboardingMatches => 'Matches';

  @override
  String get onboardingNoResults =>
      'We did not find the team. Try a shorter name, or ask the team leader for a link.';

  @override
  String get onboardingFailure => 'Something went wrong';

  @override
  String get externalPlayerTitle => 'Add external player';

  @override
  String get externalPlayerNameHint => 'Player name';

  @override
  String get externalPlayerAdd => 'Add';

  @override
  String get externalPlayerCancel => 'Cancel';

  @override
  String get externalPlayerCreateButton => 'Create external player';

  @override
  String get externalPlayerAddFailed =>
      'The external player could not be added. Please try again.';

  @override
  String get matchDelete => 'Delete match';

  @override
  String get matchEventDelete => 'Delete event';

  @override
  String get matchEventReorderTooltip => 'Drag to change the order';

  @override
  String get matchEventReorderFailed =>
      'Could not save the event order. Please try again.';

  @override
  String get externalPlayerDelete => 'Delete external player';

  @override
  String get matchDeleteConfirmation => 'This cannot be undone.';

  @override
  String get matchDeleteFailed => 'Could not delete. Please try again.';

  @override
  String get externalPlayerDeleteInUse =>
      'This player is used in match events or MOTM. Remove those first.';

  @override
  String get matchPollLoadPlayersFailed =>
      'Could not load players for the poll. Please try again.';

  @override
  String get matchPollUnknownPlayer => 'Unknown player';

  @override
  String get matchTimelineHalftime => 'Half-time';

  @override
  String get matchTimelineGoal => 'Goal';

  @override
  String get matchTimelineSubstitution => 'Substitution';

  @override
  String get matchResultReminderTitle => 'Type match result';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get maintenanceMessage =>
      'Kopa is under maintenance and will be back soon.';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonOk => 'OK';

  @override
  String get lineupVisibilityRevealMessage =>
      'The team will be notified and able to see the lineup.';

  @override
  String get lineupVisibilityRevealConfirm => 'OK, understood';

  @override
  String get lineupVisibilityRevealCancel => 'Cancel';

  @override
  String get lineupUnsavedChangesTitle => 'You forgot to save the lineup';

  @override
  String get lineupUnsavedChangesMessage =>
      'Would you like to save your changes before leaving?';

  @override
  String get lineupUnsavedChangesSave => 'Save';

  @override
  String get lineupUnsavedChangesDiscard => 'Don\'t save';

  @override
  String get fineTypeDeleteFailureTitle => 'Could not delete fine type';

  @override
  String get fineTypeDeleteInUseMessage =>
      'This fine type is already used by existing fines.';

  @override
  String get teamLogoEditButton => 'Change team logo';

  @override
  String get teamLogoEditTitle => 'Change team logo';

  @override
  String get teamLogoBackgroundColor => 'Background color';

  @override
  String get teamLogoShape => 'Shape';

  @override
  String get teamLogoPattern => 'Pattern';

  @override
  String get teamLogoSave => 'Save logo';

  @override
  String get teamLogoSaveFailure => 'Could not save the team logo.';

  @override
  String get matchPollTitle => 'Player of the match';

  @override
  String matchPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '1 vote',
    );
    return '$_temp0';
  }

  @override
  String get matchPollEdit => 'Edit poll';

  @override
  String get matchPollShowAllVotes => 'Show all votes';

  @override
  String get matchPollHideVotes => 'Hide votes';

  @override
  String get matchPollCreateTitle => 'Add poll';

  @override
  String get matchPollEditTitle => 'Edit poll';

  @override
  String get matchPollCreateAction => 'Create poll';

  @override
  String get matchPollSaveAction => 'Save changes';

  @override
  String get matchPollCreating => 'Creating...';

  @override
  String get matchPollSaving => 'Saving...';

  @override
  String get matchPollErrorTitle => 'Error';

  @override
  String get eventCreateTitle => 'Create event';

  @override
  String get eventCreateMatch => 'Create match';

  @override
  String get eventCreateTraining => 'Create training';

  @override
  String get eventTypeMatch => 'Match';

  @override
  String get eventTypeTraining => 'Training';

  @override
  String get eventTraining => 'Training';

  @override
  String get eventTrainingCategory => 'Category';

  @override
  String get eventTrainingCategoryHint => 'E.g. passing, drills or defence';

  @override
  String get eventCreateChoose => 'What do you want to create?';

  @override
  String get eventOpenMatch => 'Open match';

  @override
  String get eventOpenTraining => 'Open training';

  @override
  String get eventTrainingTime => 'Training time';

  @override
  String get eventCreateTrainingLocationHint => 'E.g. training pitch';

  @override
  String get eventCreateTrainingMissingFields =>
      'Enter a location and choose a date and time.';

  @override
  String get eventCreateTrainingFailed => 'Could not create the training.';

  @override
  String get eventCreateMatchFailed => 'Could not create the match.';

  @override
  String get eventCreateFailed => 'The event could not be created.';

  @override
  String get eventRsvpFailed =>
      'Could not update your attendance. Please try again.';

  @override
  String get eventEditTraining => 'Edit training';

  @override
  String get eventEditTrainingAction => 'Edit training';

  @override
  String get eventDeleteTraining => 'Delete training';

  @override
  String get eventSaveTraining => 'Save';

  @override
  String get eventCreateAction => 'Create';

  @override
  String get eventSelectDateTime => 'Choose date and time';

  @override
  String get eventRepeatWeekly => 'Repeat weekly';

  @override
  String get eventRepeatWeekdays => 'Choose weekdays and times';

  @override
  String get eventRepeatUntil => 'Repeat until';

  @override
  String get eventRepeatUntilHint => 'Choose an end date';

  @override
  String get eventRepeatMissingWeekday =>
      'Choose at least one weekday for the repetition.';

  @override
  String get eventRepeatMissingEndDate =>
      'Choose when the repetition should stop.';

  @override
  String get eventRepeatEndBeforeStart =>
      'The end date must be on or after the start date.';

  @override
  String get eventRepeatTooMany =>
      'This creates too many trainings. Choose an earlier end date.';

  @override
  String get eventUpdateTrainingFailed =>
      'Could not save the training changes.';

  @override
  String get eventWeekdayMonday => 'Monday';

  @override
  String get eventWeekdayTuesday => 'Tuesday';

  @override
  String get eventWeekdayWednesday => 'Wednesday';

  @override
  String get eventWeekdayThursday => 'Thursday';

  @override
  String get eventWeekdayFriday => 'Friday';

  @override
  String get eventWeekdaySaturday => 'Saturday';

  @override
  String get eventWeekdaySunday => 'Sunday';

  @override
  String get matchPollNoParticipants =>
      'No participants are registered for this match. Update attendance to create a poll.';

  @override
  String get matchEventPlayer => 'Player';

  @override
  String get matchEventScorer => 'Goalscorer';

  @override
  String get matchEventPlayerIn => 'Player on';

  @override
  String get matchEventPlayerOut => 'Player off';

  @override
  String get matchEventShooter => 'Taker';

  @override
  String get matchEventAssist => 'Assist (optional)';

  @override
  String get matchEventYellowCard => 'Yellow card';

  @override
  String get matchEventRedCard => 'Red card';

  @override
  String get matchEventPenalty => 'Penalty kick';

  @override
  String get matchEventSaveFailed =>
      'Could not save the events. Please try again.';

  @override
  String get matchEventTimelineTitle => 'Match events';

  @override
  String get matchEventEmptyTitle => 'No events yet';

  @override
  String get matchEventEmptyDescription =>
      'Add goals, cards and substitutions. The minute is optional.';

  @override
  String get matchEventAddAction => '+ Add event';

  @override
  String matchEventPlayerOff(String playerName) {
    return 'Off: $playerName';
  }

  @override
  String get mobilePayBoxMissing => 'MobilePay Box missing';

  @override
  String get mobilePayBoxOwnerRequired =>
      'The team owner must add the MobilePay Box payment link first.';

  @override
  String get mobilePayBoxAdd => 'Add Box link';

  @override
  String get mobilePayBoxInvalid =>
      'Paste the full MobilePay Box payment link. A short code such as 5289PN is not enough.';

  @override
  String get mobilePayOpenFailed =>
      'Could not open MobilePay. Check that the app is installed and try again.';

  @override
  String get mobilePayBoxLinkRequired =>
      'This Box has a short code instead of a payment link. Ask the team owner to edit the Box and paste its shared payment link.';

  @override
  String get mobilePayGoToBox => 'Go to MobilePay Box';

  @override
  String mobilePayAmount(int amount) {
    return 'Pay $amount kr. with MobilePay';
  }

  @override
  String get matchRsvpQuestion => 'Are you coming?';

  @override
  String get matchRsvpConfirmed => 'You are registered for the match';

  @override
  String get matchRsvpTrainingConfirmed => 'You are registered for training';

  @override
  String get matchRsvpDeclinedMessage => 'You have declined';

  @override
  String get matchRsvpCancel => 'Cancel attendance';

  @override
  String get matchActionsMore => 'Match options';

  @override
  String get matchActionsEditResult => 'Edit match result';

  @override
  String get matchFabEnterResult => 'Enter match result';

  @override
  String get onboardingExit => 'Exit signup and log out';

  @override
  String get teamRoleEdit => 'Change team role';

  @override
  String get teamRoleSaveFailed => 'Could not change the role. Try again.';

  @override
  String get teamRemoveMember => 'Remove from team';

  @override
  String get teamRemoveMemberAction => 'Remove';

  @override
  String teamRemoveMemberConfirm(String name) {
    return 'Remove $name from the team? Fines and stats are kept, but signups for upcoming matches are deleted.';
  }

  @override
  String get teamRemoveMemberFailed =>
      'The player could not be removed. Try again.';

  @override
  String get teamRoleLastLeader =>
      'Assign another team leader before switching to player.';

  @override
  String get teamSquadTitle => 'Squad';

  @override
  String get teamSquadEmpty => 'No players found.';

  @override
  String get teamSquadLoadFailed =>
      'Could not load the squad. Tap to try again.';

  @override
  String get standingsPlayedShort => 'P';

  @override
  String get standingsWonShort => 'W';

  @override
  String get standingsDrawnShort => 'D';

  @override
  String get standingsLostShort => 'L';

  @override
  String get standingsGoalsShort => 'G';

  @override
  String get standingsPointsShort => 'Pts';

  @override
  String get loginServerUnreachable =>
      'Could not reach Kopa. Check your connection and try again.';

  @override
  String get homeCountdownHourUnit => 'h';

  @override
  String teamSquadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players in the squad',
      one: '1 player in the squad',
    );
    return '$_temp0';
  }

  @override
  String get fineBoxTitle => 'Fine box';

  @override
  String get fineBoxOutstanding => 'Outstanding';

  @override
  String get fineBoxGiveFine => 'Give fine';

  @override
  String get fineBoxDeposit => 'Deposit';

  @override
  String get fineBoxRecentEmpty => 'No fines given yet.';

  @override
  String get fineBoxCatalogTitle => 'Fine catalog';

  @override
  String get fineBoxCatalogEmpty => 'No fine types yet. Create the first one.';

  @override
  String fineBoxCatalogCount(int count) {
    return '$count types';
  }

  @override
  String get fineBoxDebtFreeTitle => 'Debt free!';

  @override
  String get fineBoxDebtFreeBody =>
      'You have no unpaid fines. Keep it that way.';

  @override
  String get fineBoxStatFines => 'Fines';

  @override
  String get fineBoxStatPaid => 'Paid';

  @override
  String get fineBoxMarkCashPaid => 'Or mark as paid in cash';

  @override
  String get matchTasksTitle => 'Tasks';

  @override
  String get matchTasksNoAssignee => 'Nobody chosen yet';

  @override
  String get matchTasksNextInLine => 'Next in line';

  @override
  String get matchTasksOneOffBadge => 'This match only';

  @override
  String get matchTasksAddOneOff => 'Add task for this match';

  @override
  String get matchTasksNameLabel => 'Task name';

  @override
  String get matchTasksOneOffNameHint => 'E.g. balls or water';

  @override
  String get matchTasksPickResponsible => 'Who is responsible?';

  @override
  String get matchTasksNobodyYet => 'Choose later';

  @override
  String get matchTasksSelectedTag => 'Selected';

  @override
  String get matchTasksNotSelected => 'Not selected';

  @override
  String get matchTasksChangeResponsible =>
      'Tap a player to hand the task over.';

  @override
  String get matchTasksQueueTitle => 'Queue';

  @override
  String get matchTasksCreateConfirm => 'Create';

  @override
  String get matchTasksCancel => 'Cancel';

  @override
  String get matchTasksSave => 'Save';

  @override
  String get matchTasksDelete => 'Delete task';

  @override
  String matchTasksDeleteConfirm(String task) {
    return 'Delete $task? Its queue is deleted too.';
  }

  @override
  String matchTasksDeleteOneOffConfirm(String task) {
    return 'Delete $task from this match?';
  }

  @override
  String get matchTasksReset => 'Reset queue';

  @override
  String get matchTasksResetConfirm =>
      'Reset the queue to the order players joined the team?';

  @override
  String get matchTasksError =>
      'The task could not be updated. Please try again.';

  @override
  String get matchTasksEmptyLeader =>
      'No tasks yet. Create recurring tasks such as beer and laundry in the team settings.';

  @override
  String get matchTasksManage => 'Recurring tasks';

  @override
  String get teamTasksTitle => 'Match tasks';

  @override
  String get teamTasksIntro =>
      'Recurring tasks rotate on every match. The player highest in the queue who is selected gets the task and moves to the back once the match is played. Nobody has to tick anything off. If somebody else did it, pick them on the match: they move to the back, and whoever should have done it is first in line next time.';

  @override
  String get teamTasksEmpty =>
      'No recurring tasks yet. Create e.g. beer, laundry or the candy bag.';

  @override
  String get teamTasksCreate => 'New recurring task';

  @override
  String get teamTasksNameHint => 'E.g. beer or laundry';

  @override
  String get teamTasksRename => 'Rename';

  @override
  String get teamTasksQueueHint => 'Drag the handle to change the order.';

  @override
  String teamTasksPlayers(int count) {
    return '$count players in the queue';
  }

  @override
  String get teamRoleFineAdmin => 'Fine admin';

  @override
  String get teamRoleMakeFineAdmin => 'Make fine admin';

  @override
  String get teamRoleRemoveFineAdmin => 'Remove as fine admin';

  @override
  String get teamRoleStopPlaying => 'Does not play matches';

  @override
  String get teamRoleStartPlaying => 'Also plays matches';

  @override
  String get teamRoleNotPlaying => 'Not playing';

  @override
  String get fineBoxWithdraw => 'Withdraw';

  @override
  String get fineBoxWithdrawTitle => 'Withdraw from the fine box';

  @override
  String fineBoxWithdrawIntro(int amount) {
    return 'Record how much you took from the box. There is $amount kr. in the box now.';
  }

  @override
  String get fineBoxWithdrawAmountHint => 'Amount';

  @override
  String get fineBoxWithdrawNoteHint => 'What was the money for? (optional)';

  @override
  String get fineBoxWithdrawSave => 'Record withdrawal';

  @override
  String get fineBoxWithdrawInvalidAmount => 'Enter an amount above 0 kr.';

  @override
  String get fineBoxWithdrawTooMuch =>
      'There is not that much money in the box.';

  @override
  String get fineBoxWithdrawFailed =>
      'Could not record the withdrawal. Try again.';

  @override
  String get fineBoxWithdrawalNoNote => 'Withdrawal';

  @override
  String get fineBoxWithdrawalUnknownUser => 'Former player';

  @override
  String mobilePayPaidTitle(int amount) {
    return 'Have you paid $amount kr?';
  }

  @override
  String get mobilePayPaidBody =>
      'We can\'t see MobilePay payments in Kopa. If you say yes, the selected fines are marked as paid.';

  @override
  String get mobilePayPaidYes => 'Yes';

  @override
  String get mobilePayPaidNo => 'No';

  @override
  String get mobilePayPaidSaveFailed =>
      'Your payment could not be saved. Please try again.';

  @override
  String get fineBoxSeeAll => 'See all';

  @override
  String get fineBoxAllFinesTitle => 'All fines';

  @override
  String get fineBoxDeleteFine => 'Delete fine';

  @override
  String get fineBoxDeleteCancel => 'Cancel';

  @override
  String get fineBoxDeleteFailed => 'The fine could not be deleted. Try again.';

  @override
  String fineBoxPlayerFineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fines',
      one: '1 fine',
    );
    return '$_temp0';
  }

  @override
  String fineBoxDeleteFineBody(String fine, String name) {
    return 'Delete $fine for $name? This cannot be undone.';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navMatches => 'Matches';

  @override
  String get navStatistics => 'Statistics';

  @override
  String get navSquad => 'Squad';

  @override
  String get navFineBox => 'Fine box';

  @override
  String get uiChooseDbuTeam => 'Choose DBU team';

  @override
  String uiDbuNoCurrentProgram(String team) {
    return 'We couldn\'t find a current match schedule for $team on DBU. It probably hasn\'t been published yet – try again once DBU has released it.';
  }

  @override
  String get uiDbuIsThisYourTeam => 'Is this your team?';

  @override
  String get uiDbuImportThisTeam => 'Yes, import';

  @override
  String get uiDbuNotOurTeam => 'No, find the team myself';

  @override
  String get uiDbuTeamNotListed => 'Our team isn\'t listed';

  @override
  String get uiDbuFindTeamYourself => 'Find the team myself';

  @override
  String get uiDbuNoCurrentProgramTitle => 'No match schedule found';

  @override
  String get uiDbuTeamSearchTitle => 'Find your team';

  @override
  String get uiDbuClubSearchHint => 'Search for a club';

  @override
  String get uiDbuPoolFilterHint =>
      'Search series, e.g. \"serie 3\" or \"U16\"';

  @override
  String get uiDbuChangeClub => 'Change club';

  @override
  String get uiDbuNoClubsFound => 'No clubs found';

  @override
  String get uiDbuNoPoolsMatch => 'No series match your search';

  @override
  String uiDbuClubHasNoPools(String club) {
    return '$club has no current series on DBU.';
  }

  @override
  String get uiDbuPoolSearchFooter =>
      'If your team isn\'t here, DBU probably hasn\'t published its schedule yet.';

  @override
  String get uiDbuLookupFailed =>
      'Couldn\'t load data from DBU. Please try again.';

  @override
  String get uiDbuRetry => 'Try again';

  @override
  String get uiCancel => 'Cancel';

  @override
  String get uiCouldNotFetchTheInviteLink => 'Could not fetch the invite link.';

  @override
  String uiJoinOnKopa(Object a, Object b) {
    return 'Join $a on Kopa: $b';
  }

  @override
  String get uiCouldNotSaveThePositionTry =>
      'Could not save the position. Try again.';

  @override
  String get uiContinueToKopa => 'Continue to Kopa';

  @override
  String get ui7ASide => '7-a-side';

  @override
  String get ui11ASide => '11-a-side';

  @override
  String get uiShareLink => 'Share link';

  @override
  String get uiBack => 'Back';

  @override
  String get uiDbuConnected => 'DBU connected';

  @override
  String get uiTeamDataHasBeenImported => 'Team data has been imported';

  @override
  String get uiCouldNotValidateTheInvitation =>
      'Could not validate the invitation';

  @override
  String get uiNetworkError => 'Network error';

  @override
  String get uiNotLoggedIn => 'Not logged in';

  @override
  String get uiCouldNotJoinTheTeam => 'Could not join the team';

  @override
  String get uiCouldNotFetchTheCode => 'Could not fetch the code';

  @override
  String get uiCouldNotRotateTheCode => 'Could not rotate the code';

  @override
  String get uiCouldNotCreateTheTeam => 'Could not create the team';

  @override
  String get uiCouldNotSearchForTeams => 'Could not search for teams';

  @override
  String get uiCouldNotSendTheRequest => 'Could not send the request';

  @override
  String get uiCouldNotFetchTheRequest => 'Could not fetch the request';

  @override
  String get uiCouldNotFetchTheRequests => 'Could not fetch the requests';

  @override
  String get uiCouldNotProcessTheRequest => 'Could not process the request';

  @override
  String get uiCouldNotCancelTheRequest => 'Could not cancel the request';

  @override
  String get uiInvalidInvitation => 'Invalid invitation';

  @override
  String get uiSomethingWentWrongPleaseTryAgain =>
      'Something went wrong. Please try again later.';

  @override
  String get uiTime => 'Time';

  @override
  String get uiLocation => 'Location';

  @override
  String get uiNotes => 'Notes';

  @override
  String get uiNoResponse => 'No response';

  @override
  String get uiDeclined => 'Declined';

  @override
  String get uiCouldNotChangeTheVisibilityTry =>
      'Could not change the visibility. Try again.';

  @override
  String uiReject(Object a) {
    return 'Reject $a';
  }

  @override
  String uiApprove(Object a) {
    return 'Approve $a';
  }

  @override
  String get uiNoPlayersAreAwaitingApproval =>
      'No players are awaiting approval.';

  @override
  String get uiCouldNotSaveTheLineupTry =>
      'Could not save the lineup. Try again.';

  @override
  String get uiChoosePlayer => 'Choose player';

  @override
  String uiEditFormation(Object a) {
    return 'Edit formation ($a)';
  }

  @override
  String uiMovePlayerReleaseToPlace(Object a) {
    return 'Move player: Release to place $a';
  }

  @override
  String uiBenchPlayers(Object a) {
    return 'Bench ($a players)';
  }

  @override
  String get uiNoPlayersOnTheBench => 'No players on the bench';

  @override
  String get uiHoldAPlayerAndDragTo => 'Hold a player and drag to swap places';

  @override
  String get uiChooseFormation => 'Choose formation';

  @override
  String get uiChooseTheFormationThatSuitsYour =>
      'Choose the formation that suits your next match best';

  @override
  String uiFormation(Object a) {
    return 'Formation $a';
  }

  @override
  String get uiGk => 'GK';

  @override
  String get uiStandard7ASide => 'Standard 7-a-side';

  @override
  String get uiDefensiveBalance => 'Defensive balance';

  @override
  String get uiSymmetricControl => 'Symmetric control';

  @override
  String get uiAttackingWidth => 'Attacking width';

  @override
  String get uiClassicBalance => 'Classic balance';

  @override
  String get uiMidfieldControl => 'Midfield control';

  @override
  String get uiControlledPressing => 'Controlled pressing';

  @override
  String get uiCustomLineup => 'Custom lineup';

  @override
  String get uiSettings => 'Settings';

  @override
  String get uiImportMatchSchedule => 'Import match schedule';

  @override
  String get uiFetchingLink => 'Fetching link...';

  @override
  String get uiShareKopa => 'Share Kopa';

  @override
  String get uiTeamTools => 'Team tools';

  @override
  String get uiApproveNewPlayers => 'Approve new players';

  @override
  String get uiSyncingStandings => 'Syncing standings...';

  @override
  String get uiSyncStandingsFromDbu => 'Sync standings from DBU';

  @override
  String get uiDefaultMeetingTime => 'Default meeting time';

  @override
  String get uiSavingMeetingTime => 'Saving meeting time...';

  @override
  String get uiSaveMeetingTime => 'Save meeting time';

  @override
  String get uiLoggingOut => 'Logging out...';

  @override
  String get uiLogOut => 'Log out';

  @override
  String get uiCouldNotLogOut => 'Could not log out.';

  @override
  String get uiYouMustBeOnATeam => 'You must be on a team to share Kopa.';

  @override
  String get uiCouldNotShareKopa => 'Could not share Kopa.';

  @override
  String get uiOnlyTheTeamLeaderCanChange =>
      'Only the team leader can change the meeting time.';

  @override
  String uiTheDefaultMeetingTimeIsSet(Object a) {
    return 'The default meeting time is set to $a.';
  }

  @override
  String get uiNoDefault => 'No default';

  @override
  String uiMinBeforeKickoff(Object a) {
    return '$a min before kickoff';
  }

  @override
  String uiStandingsAndPoolTeamsAreSynced(Object a) {
    return 'Standings and pool teams are synced ($a teams).';
  }

  @override
  String uiFines(Object a) {
    return 'Fines - $a';
  }

  @override
  String get uiUserNotLoggedIn => 'User not logged in';

  @override
  String get uiCouldNotFetchDashboardData => 'Could not fetch dashboard data';

  @override
  String get uiCalendar => 'Calendar';

  @override
  String get uiProfile => 'Profile';

  @override
  String get uiTeam => 'Team';

  @override
  String get uiLatestMatch => 'Latest match';

  @override
  String get uiStandings => 'Standings';

  @override
  String get uiANewSeasonHasStartedAnd =>
      'A new season has started and the match schedule has been imported.';

  @override
  String get uiTheMatchScheduleHasBeenUpdated =>
      'The match schedule has been updated.';

  @override
  String get uiStartNewSeason => 'Start new season?';

  @override
  String get uiUpdateCurrent => 'Update current';

  @override
  String get uiStartNewSeason2 => 'Start new season';

  @override
  String get uiMissingResults => 'Missing results';

  @override
  String get uiGoBack => 'Go back';

  @override
  String get uiStartAnyway => 'Start anyway';

  @override
  String get uiSpring => 'Spring';

  @override
  String get uiSummer => 'Summer';

  @override
  String get uiAutumn => 'Autumn';

  @override
  String get uiWinter => 'Winter';

  @override
  String get uiNoTeamSelected => 'No team selected.';

  @override
  String get uiTeamKeyFigures => 'Team key figures';

  @override
  String get uiTeamForm => 'Team form';

  @override
  String get uiForThisSeason => 'For this season.';

  @override
  String get uiVotes => 'Votes';

  @override
  String get uiNoDataYet => 'No data yet.';

  @override
  String get uiSomeResultsAreLockedSeePlayer =>
      'Some results are locked. See Player+ to unlock the full table.';

  @override
  String get uiTheSeasonSInternalCompetitionStarts =>
      'The season\'s internal competition starts here.';

  @override
  String get uiSeasonDuels => 'Season duels';

  @override
  String get uiBestPlayer => 'Best player';

  @override
  String get uiMostGoals => 'Most goals';

  @override
  String get uiMostAssists => 'Most assists';

  @override
  String get uiMostCards => 'Most cards';

  @override
  String get uiCards => 'Cards';

  @override
  String get uiFineKing => 'Fine king';

  @override
  String get uiInternalTables => 'Internal tables';

  @override
  String get uiSeasonCompetitionsForOverallMvpGoals =>
      'Season competitions for overall, MVP, goals, assists, cards and fines across the team.';

  @override
  String get uiLeagueComparison => 'League comparison';

  @override
  String get uiComparePlayersWithOtherTeamsIn =>
      'Compare players with other teams in the same league once DBU data is synced.';

  @override
  String get uiHiddenPatterns => 'Hidden patterns';

  @override
  String get uiFormCurvesStreaksAndSmallInternal =>
      'Form curves, streaks and small internal competitions based on your own match data.';

  @override
  String get uiTheTeamCompetitionBuiltAutomaticallyFrom =>
      'The team competition built automatically from your match data — goals, assists, streaks and bonuses.';

  @override
  String get uiCloseCalendar => 'Close calendar';

  @override
  String get uiPreviousMonth => 'Previous month';

  @override
  String get uiNextMonth => 'Next month';

  @override
  String uiCalendarDay(Object a) {
    return 'Calendar day $a';
  }

  @override
  String get uiCouldNotFetchPointDetails => 'Could not fetch point details.';

  @override
  String get uiPointsStory => 'Points story';

  @override
  String get uiNoPointsInTheSelectedPeriod =>
      'No points in the selected period.';

  @override
  String uiOnTheTeam(Object a) {
    return '#$a on the team';
  }

  @override
  String get uiLeading => 'Leading';

  @override
  String get uiMovement => 'Movement';

  @override
  String get uiTable => 'Table';

  @override
  String get uiNoPointsYetRecordMatchData =>
      'No points yet. Record match data to start the team competition.';

  @override
  String get uiRestOfTheTeam => 'Rest of the team';

  @override
  String get uiTheTeamCompetition => 'The team competition';

  @override
  String get uiWhoIsNinForm => 'Who is in form?';

  @override
  String get uiMatchDataStreaksAndBonusesIn =>
      'Match data, streaks and bonuses in one place.';

  @override
  String get uiChoosePosition => 'Choose position';

  @override
  String get uiAllPositions => 'All positions';

  @override
  String get uiWhichPositionDoYouPlay => 'Which position do you play?';

  @override
  String get uiYourPositionGivesThePointRules =>
      'Your position gives the point rules the right weight.';

  @override
  String uiPoints(Object a) {
    return '$a points';
  }

  @override
  String get uiPleaseEnterYourEmail => 'Please enter your email';

  @override
  String get uiName => 'Name';

  @override
  String get uiPassword => 'Password';

  @override
  String get uiCreateAccount => 'Create account';

  @override
  String get uiHomeTeam => 'Home team';

  @override
  String get uiEGSNderjyske => 'E.g. Sønderjyske';

  @override
  String get uiAwayTeam => 'Away team';

  @override
  String get uiEGAgf => 'E.g. AGF';

  @override
  String get uiEGSydbankPark => 'E.g. Sydbank Park';

  @override
  String get uiOptionalComments => 'Optional comments';

  @override
  String get uiFillInBothTeamsAndThe =>
      'Fill in both teams and the location, and choose a date.';

  @override
  String get uiTheFirstAndSecondTeamCannot =>
      'The first and second team cannot be the same.';

  @override
  String get uiNoStandingsAvailable => 'No standings available';

  @override
  String uiTeams(Object a) {
    return '$a teams';
  }

  @override
  String get uiLeague => 'League';

  @override
  String uiLeague2(Object a) {
    return 'League $a';
  }

  @override
  String get uiTheSeasonSInternalLeague => 'The season\'s internal league';

  @override
  String get uiYourOverallRanking => 'Your overall ranking';

  @override
  String get uiMvpCardsAndFines => 'MVP, cards and fines';

  @override
  String get uiTheSeasonDuel => 'The season duel';

  @override
  String get ui84Points => '84 points';

  @override
  String get ui79Points => '79 points';

  @override
  String get uiYou => 'You?';

  @override
  String get uiPoints3 => '? points';

  @override
  String get uiSeeTheCompetitions => 'See the competitions';

  @override
  String get uiOverallPlayerOfTheMatchGoals =>
      'Overall, player of the match, goals, assists, cards and fines in one internal season battle.';

  @override
  String get uiEG100 => 'E.g. 100';

  @override
  String get uiRegistrationFailed => 'Registration failed';

  @override
  String get uiPleaseEnterYourPassword => 'Please enter your password';

  @override
  String get uiLoginFailed => 'Login failed';

  @override
  String get uiLogIn => 'Log in';

  @override
  String get uiNoMatchesFound => 'No matches found.';

  @override
  String get uiGoalkeeper => 'Goalkeeper';

  @override
  String get uiDefence => 'Defence';

  @override
  String get uiMidfield => 'Midfield';

  @override
  String get uiAttack => 'Attack';

  @override
  String get squadNoPosition => 'No position';

  @override
  String get uiMatchEvents => 'Match events';

  @override
  String get ui3Months => '3 months';

  @override
  String get uiSeason2 => 'Season';

  @override
  String get uiAll => 'All';

  @override
  String get uiCentreBack => 'Centre back';

  @override
  String get uiBackWingback => 'Back / wingback';

  @override
  String get uiDefensiveMidfield => 'Defensive midfield';

  @override
  String get uiAttackingMidfield => 'Attacking midfield';

  @override
  String get uiWinger => 'Winger';

  @override
  String get uiStriker => 'Striker';

  @override
  String get uiStillToBePaid => 'Still to be paid';

  @override
  String get uiAmountToDeposit => 'Amount to deposit';

  @override
  String get uiPleaseEnterAnAmountGreaterThan =>
      'Please enter an amount greater than 0 kr.';

  @override
  String get uiCouldNotFetchTheDbuImport =>
      'Could not fetch the DBU import logic from the server.';

  @override
  String get uiDbuLogin => 'DBU login';

  @override
  String get uiSyncStandings => 'Sync standings';

  @override
  String get uiLoading => 'Loading';

  @override
  String get uiCouldNotProcessTheRequest2 => 'Could not process the request.';

  @override
  String get uiTeamRequests => 'Team requests';

  @override
  String uiAwaitingApproval(Object a) {
    return 'Awaiting approval ($a)';
  }

  @override
  String get uiNewRequest => 'New request';

  @override
  String uiRequested(Object a, Object b) {
    return 'Requested $a/$b';
  }

  @override
  String get uiAddNoteOptional => 'Add note (optional)';

  @override
  String get uiCouldNotFetchPolls => 'Could not fetch polls.';

  @override
  String get uiWon => 'Won';

  @override
  String get uiDrawn => 'Drawn';

  @override
  String get uiLost => 'Lost';

  @override
  String get uiCouldNotCreateThePoll => 'Could not create the poll.';

  @override
  String get uiCastAtLeastOneVoteTo =>
      'Cast at least one vote to save the poll.';

  @override
  String get uiCouldNotSaveThePoll => 'Could not save the poll.';

  @override
  String get uiThereAreNoMatchesToCreate =>
      'There are no matches to create a poll for.';

  @override
  String get uiChooseAValidMatch => 'Choose a valid match.';

  @override
  String get uiAPollAlreadyExistsForThe =>
      'A poll already exists for the match. Choose another match.';

  @override
  String get uiCastAtLeastOneVoteTo2 =>
      'Cast at least one vote to create a poll.';

  @override
  String get uiKopaCouldNotStart => 'Kopa could not start.';

  @override
  String uiOpenMatch(Object a) {
    return 'Open match: $a';
  }

  @override
  String get uiBringYourTeamNtogether => 'Bring your team\ntogether';

  @override
  String get uiMyStats => 'My stats';

  @override
  String get uiCardsYR => 'Cards (Y/R)';

  @override
  String get uiShowFullTable => 'SHOW FULL TABLE';

  @override
  String get uiNoRanking => 'No ranking';

  @override
  String get uiSomethingWentWrongDuringLoginTry =>
      'Something went wrong during login. Try again.';

  @override
  String get uiSomethingWentWrongDuringRegistrationTry =>
      'Something went wrong during registration. Try again.';

  @override
  String get uiCouldNotFetchSeasons => 'Could not fetch seasons';

  @override
  String get uiCouldNotStartANewSeason => 'Could not start a new season';

  @override
  String get uiUpdateRequired => 'Update required';

  @override
  String get uiANewVersionOfKopaIs =>
      'A new version of Kopa is available. Please update to continue.';

  @override
  String get uiUpdateNow => 'Update now';

  @override
  String get uiMatchSchedule => 'Match schedule';

  @override
  String get uiNoDataAvailable => 'No data available';

  @override
  String get uiWin => 'Win';

  @override
  String get uiDraw => 'Draw';

  @override
  String get uiLoss => 'Loss';

  @override
  String get uiLoginFailedPleaseCheckYourCredentials =>
      'Wrong email or password';

  @override
  String get uiRegistrationFailedPleaseTryAgain =>
      'Registration failed. Please try again.';

  @override
  String get uiOutstandingFines => 'Outstanding fines';

  @override
  String get uiTrainingAttendance => 'Training attendance';

  @override
  String get uiNotSelectedYet => 'Not selected yet';

  @override
  String uiVotes3(Object a) {
    return 'Votes: $a';
  }

  @override
  String get uiCouldNotFetchTheMatchSchedule =>
      'Could not fetch the match schedule.';

  @override
  String get uiFormLast5 => 'Form (last 5)';

  @override
  String get uiNotAssigned => 'Not assigned';

  @override
  String get uiCouldNotFetchInForm => 'Could not fetch In-form.';

  @override
  String uiTeamBadge(Object a) {
    return '$a team badge';
  }

  @override
  String uiTeamLeaderNames(Object a) {
    return 'Team leader: $a';
  }

  @override
  String get uiLandingIntro =>
      'Matches, line-ups and the fine box. Your place is ready.';

  @override
  String get uiNewSeasonBody =>
      'There is already an active season. You can update the current match schedule or start a new season before importing the new DBU schedule. If results are missing from the active season, Kopa warns you before the season starts.';

  @override
  String uiMissingResultsBody(Object a, Object b) {
    return 'Results are missing for $a $b in the active season. You can still start a new season, but the old matches will be locked to the finished season without full results.';
  }

  @override
  String uiOneEvent(Object a) {
    return '$a event';
  }

  @override
  String uiManyEvents(Object a) {
    return '$a events';
  }

  @override
  String get uiMatchSingular => 'match';

  @override
  String get uiMatchPlural => 'matches';

  @override
  String get uiWeekdayInitials => 'M,T,W,T,F,S,S';

  @override
  String get uiPositionLeftBack => 'Left back';

  @override
  String get uiPositionCentreBack => 'Centre back';

  @override
  String get uiPositionRightBack => 'Right back';

  @override
  String get uiPositionLeftMidfield => 'Left midfield';

  @override
  String get uiPositionCentralMidfield => 'Central midfield';

  @override
  String get uiPositionRightMidfield => 'Right midfield';

  @override
  String get uiPositionLeftWing => 'Left wing';

  @override
  String get uiPositionRightWing => 'Right wing';

  @override
  String get uiPositionShortGoalkeeper => 'GK';

  @override
  String get uiPositionShortLeftBack => 'LB';

  @override
  String get uiPositionShortRightBack => 'RB';

  @override
  String get uiPositionShortLeftMidfield => 'LM';

  @override
  String get uiPositionShortRightMidfield => 'RM';

  @override
  String get uiPositionShortLeftWing => 'LW';

  @override
  String get uiPositionShortRightWing => 'RW';

  @override
  String get uiPositionShortDefender => 'D';

  @override
  String get uiPositionShortForward => 'F';

  @override
  String get uiPointsLabel => 'points';

  @override
  String get uiPlayerPlusIntro =>
      'Who becomes the team\'s best player, who wins player of the match most often, and who ends up on top of the fun tables? Use this page as an overview of the Player+ universe.';

  @override
  String uiStartupFailedWithError(Object a) {
    return 'Kopa could not start.\n$a';
  }

  @override
  String get uiFindingNextSeason =>
      'Looking for the team\'s next season on DBU…';

  @override
  String get uiNextSeasonFoundTitle => 'Next season found';

  @override
  String get uiNextSeasonFoundBody =>
      'We found the team\'s next tournament on DBU, based on the season you just played. Choose it to start the new season and import its match schedule.';

  @override
  String uiNextSeasonMatches(int count, String date) {
    return '$count matches · first match $date';
  }

  @override
  String get uiFindOnDbuMyself => 'Find it on DBU myself';

  @override
  String get matchSeasonPickerTitle => 'Choose season';

  @override
  String get matchSeasonActive => 'Active';

  @override
  String get matchSeasonPreviousSeasons => 'Previous seasons';

  @override
  String get matchSeasonFinished => 'Finished season';

  @override
  String matchSeasonViewingRange(String range) {
    return 'Showing matches from $range';
  }

  @override
  String get matchSeasonBackToCurrent => 'Back to current';

  @override
  String matchSeasonStartedOn(String date) {
    return 'Started $date';
  }

  @override
  String matchSeasonSelectorLabel(String name) {
    return 'Season $name. Change season';
  }

  @override
  String get matchSeasonClose => 'Close';

  @override
  String get matchSeasonNoMatches => 'No matches in this season.';

  @override
  String get matchSeasonSummaryMatches => 'Matches';

  @override
  String get matchSeasonSummaryWon => 'Won';

  @override
  String get matchSeasonSummaryDrawn => 'Drawn';

  @override
  String get matchSeasonSummaryLost => 'Lost';

  @override
  String get resultLetterWin => 'W';

  @override
  String get resultLetterDraw => 'D';

  @override
  String get resultLetterLoss => 'L';

  @override
  String get statisticsAssists => 'Assists';

  @override
  String get statisticsFormTitle => 'Form';

  @override
  String get statisticsNoFormYet => 'No matches played yet.';

  @override
  String get inFormCategoryOffensive => 'Offensive';

  @override
  String get inFormCategoryDefensive => 'Defensive';

  @override
  String get inFormCategoryTeamResult => 'Team result';

  @override
  String get inFormCategoryDiscipline => 'Discipline';

  @override
  String get inFormCategoryParticipation => 'Participation & honours';

  @override
  String get inFormCategoryBonus => 'Streaks & bonuses';

  @override
  String get inFormCategoryOffensiveDescription =>
      'Goals, assists and other attacking actions.';

  @override
  String get inFormCategoryDefensiveDescription =>
      'Clean sheets, goals conceded and penalty saves.';

  @override
  String get inFormCategoryTeamResultDescription =>
      'Points for how the team did as a whole.';

  @override
  String get inFormCategoryDisciplineDescription =>
      'Cards and other disciplinary incidents.';

  @override
  String get inFormCategoryParticipationDescription =>
      'Playing, man of the match votes and awards.';

  @override
  String get inFormCategoryBonusDescription =>
      'Extra points for streaks, form runs and monthly or season awards.';

  @override
  String get inFormColumnPlayer => 'Player';

  @override
  String get inFormLegendLatest => 'latest';

  @override
  String get inFormLegendToFirst => 'to 1st';

  @override
  String get inFormPointsSystem => 'Points system';

  @override
  String get inFormPointsSystemIntro =>
      'Your points depend on the position you played.';

  @override
  String get inFormPointsSystemExtras =>
      'On top of this come streaks and form bonuses, plus monthly and season awards.';

  @override
  String get inFormMatches => 'Matches';

  @override
  String get inFormHome => 'Home';

  @override
  String get inFormAway => 'Away';

  @override
  String get inFormUnknownOpponent => 'Unknown opponent';

  @override
  String inFormPlayedAs(String position) {
    return 'Played as $position';
  }

  @override
  String get inFormPositionChanged => 'changed for this match';

  @override
  String get inFormEditMatch => 'Edit match data';

  @override
  String get inFormChangePosition => 'Change position';

  @override
  String get inFormMatchPosition => 'Position in this match';

  @override
  String get inFormMatchPositionHint =>
      'Played a different position than usual? Pick it here so your points match.';

  @override
  String get inFormUseProfilePosition => 'Normal position';

  @override
  String get inFormMatchDataPoints => 'Data points';

  @override
  String get inFormMatchDataPointsHint =>
      'Things the match timeline can\'t show. The decisive goal is worked out automatically, so only change it if it\'s wrong.';

  @override
  String get inFormOwnGoals => 'Own goals';

  @override
  String get inFormPenaltiesMissed => 'Missed penalties';

  @override
  String get inFormPenaltiesSaved => 'Saved penalties';

  @override
  String get inFormDecisiveGoals => 'Decisive goals';

  @override
  String get inFormSave => 'Save';

  @override
  String get inFormSaveFailed => 'Could not save. Please try again.';

  @override
  String get inFormSaved => 'Saved – points updated';

  @override
  String get inFormSeeHowPointsWork => 'How points work';

  @override
  String get inFormPointsSystemLoadFailed =>
      'Could not fetch the points system.';

  @override
  String get seasonOverEyebrow => 'Season over';

  @override
  String get seasonOverTitle => 'Good game, everyone!';

  @override
  String get seasonEmptyEyebrow => 'No matches yet';

  @override
  String get seasonEmptyTitle => 'Ready for kick-off';

  @override
  String get seasonRecapTitle => 'The season in numbers';

  @override
  String get seasonRecapMatches => 'Matches';

  @override
  String get seasonRecapRecord => 'W-D-L';

  @override
  String get seasonRecapGoals => 'Goals';

  @override
  String get seasonChecking => 'Looking for the next season on DBU…';

  @override
  String get seasonWaitingTitle => 'Waiting for the next season';

  @override
  String get seasonWaitingBody =>
      'DBU hasn\'t published your next tournament yet. We check every day and let you know as soon as it\'s ready.';

  @override
  String seasonLastChecked(String time) {
    return 'Last checked $time';
  }

  @override
  String get seasonCheckAgain => 'Check again';

  @override
  String get seasonImportAnyway => 'I know it\'s there, import anyway';

  @override
  String get seasonReadyBadge => 'New season ready';

  @override
  String get seasonReadyTitle => 'Your next season is on DBU';

  @override
  String seasonReadyMatches(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches · first $date',
      one: '1 match · first $date',
      zero: 'First match $date',
    );
    return '$_temp0';
  }

  @override
  String get seasonStartNew => 'Start new season';

  @override
  String get seasonNotThisOne => 'Not the right one? Find it on DBU';

  @override
  String get seasonManualTitle => 'Ready for a new season?';

  @override
  String get seasonManualBody =>
      'Import the match schedule from DBU to start the next season.';

  @override
  String get wrappedMissingResultEyebrow => 'The season is almost over';

  @override
  String get wrappedMissingResultTitle => 'One result is missing';

  @override
  String get wrappedMissingResultBody =>
      'Enter the result of the last match, then we can wrap up your season.';

  @override
  String wrappedMissingResultMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more matches are missing a result',
      one: '1 more match is missing a result',
    );
    return '$_temp0';
  }

  @override
  String get wrappedEnterResult => 'Enter result';

  @override
  String get wrappedMissingResultPlayerHint =>
      'The team leader enters the result, then your Season Wrapped is ready.';

  @override
  String get wrappedTeaserEyebrow => 'Season Wrapped';

  @override
  String get wrappedTeaserTitle => 'Your season is wrapped';

  @override
  String get wrappedTeaserBody =>
      'Top scorer, man of the match and your own season.';

  @override
  String get wrappedTeaserCta => 'Watch your Wrapped';

  @override
  String get wrappedSkip => 'Skip – go to the next season';

  @override
  String get wrappedWatchAgain => 'Watch your Season Wrapped again';

  @override
  String wrappedProgress(int current, int total) {
    return 'Season Wrapped · $current/$total';
  }

  @override
  String get wrappedClose => 'Close';

  @override
  String get wrappedCustomize => 'Customize Wrapped';

  @override
  String get wrappedPrevious => 'Previous slide';

  @override
  String get wrappedNext => 'Next slide';

  @override
  String get wrappedIntroTitle => 'Your season,\nwrapped\nup.';

  @override
  String wrappedIntroBody(int matches, int goals) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: '$matches matches',
      one: '1 match',
    );
    return '$_temp0. $goals goals. One team. Let\'s look back.';
  }

  @override
  String get wrappedTapToContinue => 'Tap to continue →';

  @override
  String get wrappedTeamEyebrow => 'The team in numbers';

  @override
  String wrappedTeamWinsLabel(int played) {
    return 'wins\nin $played matches';
  }

  @override
  String wrappedTeamDrawsLosses(int draws, int losses) {
    return '$draws draws · $losses losses';
  }

  @override
  String get wrappedGoalsFor => 'goals scored';

  @override
  String get wrappedGoalsAgainst => 'goals conceded';

  @override
  String get wrappedLastFive => 'Last matches';

  @override
  String get wrappedFormWin => 'W';

  @override
  String get wrappedFormDraw => 'D';

  @override
  String get wrappedFormLoss => 'L';

  @override
  String wrappedBestStreak(int count) {
    return 'Best run: $count wins in a row.';
  }

  @override
  String wrappedYouEyebrow(String name) {
    return 'Your season, $name';
  }

  @override
  String get wrappedMatchesPlayed => 'matches played';

  @override
  String get wrappedGoals => 'goals';

  @override
  String get wrappedAssists => 'assists';

  @override
  String get wrappedTraining => 'training';

  @override
  String get wrappedYouTopAttendance => 'Nobody played more matches than you.';

  @override
  String wrappedYouMoreMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Only $count players played more matches than you.',
      one: 'Only one player played more matches than you.',
    );
    return '$_temp0';
  }

  @override
  String get wrappedFormEyebrow => 'Kopa form';

  @override
  String get wrappedFormYouFinished => 'You finished';

  @override
  String wrappedFormOfPlayers(int count) {
    return 'of $count\nplayers';
  }

  @override
  String wrappedFormWinner(String name) {
    return '$name won Kopa form';
  }

  @override
  String get wrappedYouSuffix => '(you)';

  @override
  String get wrappedGoalsEyebrow => 'Top scorer';

  @override
  String wrappedGoalsLine(int goals, int percent) {
    return '$goals goals · $percent% of the team\'s goals';
  }

  @override
  String get wrappedAssistsEyebrow => 'Assist king';

  @override
  String wrappedAssistsLine(int count) {
    return '$count assists for teammates';
  }

  @override
  String get wrappedDuoTitle => 'Duo of the season';

  @override
  String wrappedDuoGoals(int count) {
    return '$count goals together';
  }

  @override
  String get wrappedMotmEyebrow => 'Man of the match';

  @override
  String wrappedMotmLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'voted best $count times by the team',
      one: 'voted best once by the team',
    );
    return '$_temp0';
  }

  @override
  String wrappedSeasonMatches(int count) {
    return 'The season\'s $count matches';
  }

  @override
  String get wrappedIronEyebrow => 'Iron man';

  @override
  String get wrappedIronAll => 'Played every single match.';

  @override
  String get wrappedIronMost => 'Played the most matches.';

  @override
  String get wrappedFinesEyebrow => 'Fine king';

  @override
  String get wrappedFinesLine => 'into the fine box this season';

  @override
  String wrappedFinesTotal(String amount) {
    return 'The team collected $amount in total.';
  }

  @override
  String get wrappedCardsEyebrow => 'Card king';

  @override
  String wrappedCardsLine(int yellow, int red) {
    return '$yellow yellow · $red red';
  }

  @override
  String get wrappedCardsFooter => 'The referee\'s best friend.';

  @override
  String get wrappedLanternEyebrow => 'The red lantern';

  @override
  String wrappedLanternLine(int rank, int count) {
    return 'no. $rank of $count in Kopa form';
  }

  @override
  String get wrappedLanternFooter =>
      'Someone has to keep the lantern lit. Next season is a new chance.';

  @override
  String get wrappedOutroTitle => 'Awards of the season';

  @override
  String get wrappedOutroYou => 'Your season';

  @override
  String wrappedOutroYouLine(int goals, int assists) {
    return '$goals goals · $assists assists';
  }

  @override
  String get wrappedShare => 'Share your Wrapped';

  @override
  String get wrappedShareText => 'Our season in Kopa';

  @override
  String get wrappedContinue => 'On to the next season';

  @override
  String get wrappedSettingsTitle => 'What goes in the Wrapped?';

  @override
  String get wrappedSettingsBody =>
      'We found the categories your team has data for. Switch off the ones you don\'t want.';

  @override
  String get wrappedSettingsSave => 'Save';

  @override
  String get wrappedSettingsError => 'Couldn\'t save. Try again.';

  @override
  String get wrappedSettingsNoData => 'Not enough data this season';

  @override
  String wrappedDetailForm(int count) {
    return '$count players with Kopa form points';
  }

  @override
  String wrappedDetailGoals(int count) {
    return '$count goals recorded';
  }

  @override
  String wrappedDetailAssists(int count) {
    return '$count assists recorded';
  }

  @override
  String wrappedDetailMotm(int count) {
    return 'Votes in $count matches';
  }

  @override
  String wrappedDetailIron(int count) {
    return 'Most matches: $count';
  }

  @override
  String wrappedDetailFines(String amount) {
    return '$amount in fines';
  }

  @override
  String wrappedDetailCards(int count) {
    return '$count cards recorded';
  }

  @override
  String get wrappedDetailLantern => 'Fun award · last in Kopa form';

  @override
  String get fineBoxMarkPaid => 'Mark as paid';

  @override
  String fineBoxMarkPaidBody(String fine, String name) {
    return 'Mark $fine for $name as paid? The amount goes into the fine box.';
  }

  @override
  String fineBoxMarkAllPaid(String amount) {
    return 'Mark all as paid ($amount)';
  }

  @override
  String fineBoxMarkAllPaidBody(String name, String amount) {
    return 'Mark all of $name\'s unpaid fines ($amount) as paid? The amount goes into the fine box.';
  }

  @override
  String get fineBoxMarkPaidFailed =>
      'The fine could not be marked as paid. Try again.';

  @override
  String get fineDetailPlayer => 'Player';

  @override
  String get fineDetailAmount => 'Amount';

  @override
  String get fineDetailStatus => 'Status';

  @override
  String get fineDetailUnpaid => 'Not paid';

  @override
  String get fineDetailGiven => 'Given';

  @override
  String get fineDetailMatch => 'Match';

  @override
  String get fineDetailNote => 'Note';

  @override
  String get fineDetailClose => 'Close';

  @override
  String get fineAssignNoMatch => 'No match';

  @override
  String get fineAssignPickMatch => 'Which match was the fine given at?';

  @override
  String fineMatchAgainst(String opponent) {
    return 'vs $opponent';
  }

  @override
  String get homeNextTraining => 'Next training';

  @override
  String get wrappedAssistsLeaders => 'Most assists';

  @override
  String get settingsSectionMatches => 'Matches';

  @override
  String get settingsSectionSeason => 'Season & DBU';

  @override
  String get settingsSectionTeam => 'Team';

  @override
  String get settingsSectionMe => 'Me';

  @override
  String get settingsSectionFeatures => 'Features';

  @override
  String get settingsFeatureStatisticsTitle => 'Statistics';

  @override
  String get settingsFeatureStatisticsSubtitle =>
      'Goals, assists and leaderboards for the team';

  @override
  String get settingsFeatureFineBoxTitle => 'Fine box';

  @override
  String get settingsFeatureFineBoxSubtitle =>
      'Fines, payments and the team kitty';

  @override
  String get settingsFeaturesHint =>
      'Switching a feature off hides it for the whole team. Nothing is deleted, and you can switch it back on.';

  @override
  String get settingsPlaysMatchesTitle => 'I play matches';

  @override
  String get settingsPlaysMatchesSubtitle =>
      'Turn off if you don\'t play yourself. Then you can\'t be picked.';

  @override
  String get settingsInvitePlayers => 'Invite players';

  @override
  String settingsPendingBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players are waiting',
      one: '1 player is waiting',
    );
    return '$_temp0';
  }

  @override
  String get settingsPendingBannerBody =>
      'Approve them so they can sign up for matches.';

  @override
  String get settingsJoinRequestsNone => 'No one is waiting right now';

  @override
  String settingsJoinRequestsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waiting for approval',
      one: '1 waiting for approval',
    );
    return '$_temp0';
  }

  @override
  String get settingsTeamLogoTitle => 'Team logo';

  @override
  String get settingsTeamLogoSubtitle => 'Shape, colour and initials';

  @override
  String get settingsMatchDayTitle => 'Signup & match day';

  @override
  String get settingsMatchDayIntro => 'How matches work for the whole team.';

  @override
  String get settingsSignupQuestion => 'Who makes the squad?';

  @override
  String get settingsRsvpFirstComeDescription =>
      'Players who sign up are included automatically.';

  @override
  String get settingsRsvpLeaderDescription =>
      'Players sign up as available, and the team leader picks the squad from them.';

  @override
  String get teamRsvpSquadOption => 'Coach picks the team';

  @override
  String get settingsRsvpSquadDescription =>
      'The whole squad is available. The coach picks the team, and players only withdraw if they can\'t make it.';

  @override
  String get matchSquadAvailableTitle => 'You\'re available';

  @override
  String get matchSquadSelectedStatus => 'Selected';

  @override
  String get matchSquadAvailableStatus => 'Available';

  @override
  String get matchSquadWithdraw => 'Withdraw';

  @override
  String get settingsMeetingTimeSection => 'Meeting time';

  @override
  String get settingsMeetingTimeLabel => 'Meet before kickoff';

  @override
  String get settingsMeetingNone => 'None';

  @override
  String settingsMeetingMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String settingsMeetingPreview(String kickoff, String meeting) {
    return 'Kickoff $kickoff → meet at $meeting';
  }

  @override
  String get settingsMeetingPreviewNone =>
      'No default. You set the meeting time on each match.';

  @override
  String settingsMeetingSummary(int minutes) {
    return 'Meet $minutes min before';
  }

  @override
  String get settingsTasksSection => 'Match day tasks';

  @override
  String get settingsTasksSubtitle =>
      'Recurring tasks that rotate between players';

  @override
  String get settingsAutosaveHint => 'Changes are saved automatically';

  @override
  String get settingsSaving => 'Saving...';

  @override
  String get settingsSaved => 'Saved';

  @override
  String get settingsSaveFailed => 'Could not save. Try again.';

  @override
  String get settingsSeasonSubtitle => 'Match schedule and standings from DBU';

  @override
  String get settingsSeasonIntro =>
      'Fetch your team\'s matches and the pool standings from DBU.';

  @override
  String get settingsSeasonScheduleTitle => 'Match schedule';

  @override
  String get settingsSeasonScheduleBody =>
      'Import matches or start a new season.';

  @override
  String get settingsSeasonImportAction => 'Import';

  @override
  String get settingsSeasonStandingsTitle => 'Standings';

  @override
  String get settingsSeasonStandingsBody =>
      'Update the standings and teams in your pool.';

  @override
  String get settingsSeasonSyncAction => 'Sync';

  @override
  String get settingsSeasonDbuHint =>
      'You log in through DBU Kampklar, and Kopa fetches your team\'s data.';

  @override
  String get settingsSignupLimitSection => 'Squad spots';

  @override
  String get settingsSignupLimitToggle => 'Limit signups';

  @override
  String get settingsSignupLimitLabel => 'Spots per match';

  @override
  String settingsSignupLimitHelpOn(int count) {
    return 'When $count have signed up, the rest go on a waitlist and move up automatically if someone drops out.';
  }

  @override
  String get settingsSignupLimitHelpOff => 'Everyone who signs up is included.';

  @override
  String get settingsSignupLimitDecrease => 'Fewer spots';

  @override
  String get settingsSignupLimitIncrease => 'More spots';

  @override
  String settingsSignupLimitSummary(int count) {
    return 'max $count';
  }

  @override
  String get settingsSeasonCurrentLabel => 'Current season';

  @override
  String get settingsSeasonNone => 'No active season';

  @override
  String settingsSeasonPoolTeams(int count) {
    return '$count teams';
  }

  @override
  String get settingsSeasonStatMatches => 'matches';

  @override
  String get settingsSeasonStatPlayed => 'played';

  @override
  String get settingsSeasonStatPosition => 'place';

  @override
  String settingsSeasonPositionValue(int position) {
    return '#$position';
  }

  @override
  String get settingsSeasonFetchSection => 'Fetch from DBU';

  @override
  String settingsSeasonScheduleMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches this season',
      one: '1 match this season',
    );
    return '$_temp0';
  }

  @override
  String get settingsSeasonScheduleEmpty => 'Not imported yet';

  @override
  String settingsSeasonStandingsUpdated(String date) {
    return 'Updated $date';
  }

  @override
  String get settingsSeasonStandingsNever => 'Not fetched yet';

  @override
  String get settingsSeasonChangeSection => 'Season change';

  @override
  String get settingsSeasonNextTitle => 'Start next season';

  @override
  String settingsSeasonNextReady(String label, int count) {
    return '$label is ready on DBU with $count matches.';
  }

  @override
  String get settingsSeasonNextWaiting =>
      'DBU has not published the next season yet. You can still start it manually.';

  @override
  String get settingsSeasonNextUnknown =>
      'Import the new season\'s match schedule once DBU has published it.';

  @override
  String get settingsSeasonNextButton => 'Start new season';

  @override
  String settingsSeasonNextReadyButton(String label) {
    return 'Start $label';
  }

  @override
  String get settingsSeasonOtherSources => 'Other sources';

  @override
  String get settingsSeasonCreateMatch => 'Create match manually';

  @override
  String get settingsSeasonCreateMatchSubtitle => 'Friendlies and cup matches';

  @override
  String homeProfilePendingRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players waiting for approval',
      one: '1 player waiting for approval',
    );
    return 'Profile, $_temp0';
  }

  @override
  String get appExitConfirmTitle => 'Close Kopa?';

  @override
  String get appExitConfirmMessage => 'Do you want to close the app?';

  @override
  String get appExitConfirmExit => 'Close app';

  @override
  String get appExitConfirmStay => 'Stay';

  @override
  String get settingsSectionPrivacy => 'Privacy';

  @override
  String get settingsAnalyticsTitle => 'Share usage data';

  @override
  String get settingsAnalyticsSubtitle =>
      'Helps us improve Kopa. Your name and email are never shared';

  @override
  String get matchEventOpponentGoal => 'Opponent goal';

  @override
  String matchEventOpponentGoalFor(String team) {
    return 'Goal for $team';
  }

  @override
  String get matchEventOpponentGoalHint =>
      'The goal is shown in the match events without a player.';

  @override
  String get matchEventAddTitle => 'Add event';

  @override
  String get matchEventSaved => 'Event saved';

  @override
  String get matchEventPlayersInMatch => 'In the match';

  @override
  String get matchEventPlayersRest => 'Rest of the squad';

  @override
  String get matchEventMinuteLabel => 'Minute (optional)';

  @override
  String get matchEventSaveAndAddAnother => 'Save and add new';

  @override
  String get matchEventSave => 'Save';

  @override
  String get matchEventChoosePlayer => 'Choose player';

  @override
  String matchEventClearPlayer(String name) {
    return 'Remove $name';
  }

  @override
  String get externalPlayerTag => 'Loan player';

  @override
  String get externalPlayerSavedTitle => 'Previous loan players';

  @override
  String get externalPlayerNewTitle => 'New loan player';

  @override
  String get externalPlayerPhoneLabel => 'Mobile number (optional)';

  @override
  String get externalPlayerPhoneInvalid =>
      'Check the number. Use digits only, with an optional + first.';

  @override
  String get externalPlayerPhoneHint =>
      'With a mobile number you can text them about the match. The player is saved, so they are easy to add again.';

  @override
  String get externalPlayerAlreadyAdded => 'Already in the match';

  @override
  String get externalPlayerRemoveSaved => 'Remove from list';

  @override
  String externalPlayerRemoveSavedConfirm(String name) {
    return 'Remove $name from the list of loan players? Matches they have played are not changed.';
  }

  @override
  String get externalPlayerSendSms => 'Write text message';

  @override
  String externalPlayerSmsPromptTitle(String name) {
    return 'Text $name?';
  }

  @override
  String get externalPlayerSmsPromptBody =>
      'We open your messaging app with a message about the match. You send it yourself.';

  @override
  String get externalPlayerSmsSkip => 'Not now';

  @override
  String get externalPlayerSmsSend => 'Write text';

  @override
  String externalPlayerSmsBody(
      String name, String match, String date, String time, String location) {
    return 'Hi $name! You are in as a loan player for $match on $date at $time. Place: $location.';
  }

  @override
  String get externalPlayerSmsMatch => 'the match';

  @override
  String externalPlayerSmsMatchAgainst(String opponent) {
    return 'the match against $opponent';
  }

  @override
  String externalPlayerSmsMeeting(String time) {
    return 'We meet at $time.';
  }

  @override
  String externalPlayerSmsSignature(String team) {
    return 'Regards, $team';
  }

  @override
  String get externalPlayerSmsFailed =>
      'The messaging app could not be opened.';

  @override
  String get matchTasksHandOverHint =>
      'Tap a player to hand the task over. The queue moves on by itself once the match is played. If somebody else did it, pick them here: they move to the back, and whoever should have done it is first in line next time.';

  @override
  String get matchRsvpYouAreSelected => 'You\'re selected';

  @override
  String get matchRsvpAvailabilityQuestion => 'Can you play?';

  @override
  String matchSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String matchAvailableCount(int count) {
    return '$count available';
  }

  @override
  String get matchSelectAll => 'Select everybody';

  @override
  String get matchFactMeet => 'Meet';

  @override
  String get matchFactKickOff => 'Kick-off';

  @override
  String get matchFactTrainingStart => 'Training starts';

  @override
  String get matchFactPlace => 'Place';

  @override
  String matchFactOpenMap(String place) {
    return '$place, open map';
  }

  @override
  String get matchAnswerComing => 'I\'m coming';

  @override
  String get matchAnswerCanPlay => 'I can play';

  @override
  String get matchAnswerWaitlist => 'Waitlist';

  @override
  String get matchAnswerIn => 'You\'re in';

  @override
  String get matchAnswerOut => 'Not coming';

  @override
  String get matchAnswerNotSelected => 'Not selected';

  @override
  String get matchAnswerLeaveTitle => 'Withdraw from this match?';

  @override
  String get matchAnswerLeaveBody =>
      'You lose your place, and it can go to somebody else.';

  @override
  String matchAnswerSeeWho(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are in, see who',
      one: '1 is in, see who',
      zero: 'Nobody is in yet',
    );
    return '$_temp0';
  }

  @override
  String amountKroner(int amount) {
    final intl.NumberFormat amountNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String amountString = amountNumberFormat.format(amount);

    return '$amountString kr.';
  }

  @override
  String get fineBoxInBox => 'In the box';

  @override
  String get fineBoxWhenAllPaid => 'When everything is paid';

  @override
  String get seeMore => 'See more';

  @override
  String get statisticsTabPersonal => 'Personal';

  @override
  String get statisticsTabTeam => 'Team';

  @override
  String get statisticsTabPlayers => 'Players';

  @override
  String get statisticsTabInForm => 'In form';

  @override
  String get statisticsYourSeason => 'Your season';

  @override
  String get statisticsCompare => 'Compare';

  @override
  String statisticsCompareWith(String name) {
    return 'Compare with $name';
  }

  @override
  String statisticsCompareRow(String label, int own, String name, int other) {
    return '$label: you have $own, $name has $other';
  }

  @override
  String get statisticsYou => 'You';

  @override
  String statisticsRank(int rank) {
    return 'No. $rank';
  }

  @override
  String statisticsRankShared(int rank) {
    return 'Joint no. $rank';
  }

  @override
  String statisticsOnTheTeam(String rank) {
    return '$rank on the team';
  }

  @override
  String get statisticsNobodyYet => 'Nobody on the team yet';

  @override
  String statisticsOutOf(int count) {
    return 'Out of $count';
  }

  @override
  String statisticsYellowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yellow',
    );
    return '$_temp0';
  }

  @override
  String statisticsRedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count red',
    );
    return '$_temp0';
  }

  @override
  String get statisticsYourMatches => 'Your matches';

  @override
  String get statisticsLegendPlayed => 'Played';

  @override
  String get statisticsLegendAssist => 'Assist';

  @override
  String get statisticsLegendAbsent => 'Absent';

  @override
  String get statisticsYouWereAbsent => 'You did not play';

  @override
  String get statisticsYouPlayed => 'You played';

  @override
  String statisticsGoalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count goals',
      one: '1 goal',
    );
    return '$_temp0';
  }

  @override
  String statisticsAssistCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assists',
      one: '1 assist',
    );
    return '$_temp0';
  }

  @override
  String get statisticsWasPlayerOfTheMatch => 'player of the match';

  @override
  String get statisticsFilterAll => 'All matches';

  @override
  String get statisticsFilterWithYou => 'With you';

  @override
  String get statisticsFilterWithoutYou => 'Without you';

  @override
  String statisticsInMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return 'from $_temp0';
  }

  @override
  String get statisticsPoints => 'points';

  @override
  String get statisticsWon => 'won';

  @override
  String get statisticsDrawn => 'drawn';

  @override
  String get statisticsLost => 'lost';

  @override
  String get statisticsGoalDifference => 'Goal difference';

  @override
  String get statisticsCleanSheets => 'Clean sheets';

  @override
  String get statisticsScoredAverage => 'Scored per match';

  @override
  String get statisticsConcededAverage => 'Conceded per match';

  @override
  String get statisticsGoalsByMatch => 'Goals, match by match';

  @override
  String statisticsMatchesUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'matches',
      one: 'match',
    );
    return '$_temp0';
  }

  @override
  String get statisticsScored => 'scored';

  @override
  String get statisticsConceded => 'conceded';

  @override
  String statisticsChartRange(int from, int to, int total) {
    return 'Match $from–$to of $total';
  }

  @override
  String get statisticsChartOlder => 'Older matches';

  @override
  String get statisticsChartNewer => 'Newer matches';

  @override
  String get statisticsPlayedAll => 'You have played every match.';

  @override
  String get statisticsPlayedNone => 'You have not played a match yet.';

  @override
  String get statisticsEmptyHint =>
      'The numbers appear once the first result is in.';

  @override
  String get statisticsNoneInSeason => 'None yet';

  @override
  String inFormUpTo(String points, int rank) {
    return '$points behind no. $rank';
  }

  @override
  String inFormDownTo(String points, int rank) {
    return '$points ahead of no. $rank';
  }

  @override
  String inFormLevelWith(int rank) {
    return 'Level with no. $rank';
  }

  @override
  String get inFormYourLatestMatch => 'Your latest match';

  @override
  String get inFormFilter => 'Filter the table';

  @override
  String get inFormLatest => 'Latest';

  @override
  String get inFormUpToFirst => 'Behind no. 1';

  @override
  String get inFormFirstPlace => 'First place';

  @override
  String inFormRowLabel(String name, int rank, String points) {
    return '$name, no. $rank, $points points. See the matches';
  }

  @override
  String homeTwoMonths(String first, String second) {
    return '$first and $second';
  }

  @override
  String homeWeekLabel(String from, String to) {
    return '$from to $to';
  }

  @override
  String get homeEventStarted => 'On now';

  @override
  String get homeCountdownDaysUnit => 'd';

  @override
  String get homeCountdownMinutesUnit => 'm';

  @override
  String homeCountdownLabel(int days, int hours, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    String _temp2 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'In $_temp0, $_temp1 and $_temp2';
  }

  @override
  String homeOpenEvent(String event, String date) {
    return '$event, $date. See more';
  }

  @override
  String matchVersus(String home, String away) {
    return '$home v $away';
  }

  @override
  String get homeTasksTitle => 'Waiting for you';

  @override
  String homeTaskResult(String opponent) {
    return 'Result against $opponent';
  }

  @override
  String homeTaskDebt(String amount) {
    return 'You owe $amount';
  }

  @override
  String homeTaskFines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fines',
      one: '1 fine',
    );
    return '$_temp0';
  }

  @override
  String get homeTaskPay => 'Pay';

  @override
  String homeTaskJoin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players want to join the team',
      one: '1 player wants to join the team',
    );
    return '$_temp0';
  }

  @override
  String get homeTaskJoinHint => 'Waiting for approval';

  @override
  String get homeTaskReply => 'Answer';

  @override
  String get homePersonalStats => 'Your match';

  @override
  String homeVotesOf(int votes, int total) {
    return '$votes of $total votes';
  }

  @override
  String get homeStatGoals => 'Goals';

  @override
  String get homeStatAssists => 'Assists';

  @override
  String get homeStatForm => 'In form';

  @override
  String get homeStatRank => 'Ranking';

  @override
  String get homeStatMatches => 'Matches';

  @override
  String get homeStatVotes => 'Votes';

  @override
  String homeStatVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Votes',
      one: 'Vote',
    );
    return '$_temp0';
  }

  @override
  String get homeStatCards => 'Cards';

  @override
  String homeRank(int rank) {
    return 'No. $rank in the team';
  }

  @override
  String homeRankShared(int rank) {
    return 'Joint no. $rank in the team';
  }

  @override
  String get homeYourStatistics => 'Your statistics';

  @override
  String homeUnitGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'goals',
      one: 'goal',
    );
    return '$_temp0';
  }

  @override
  String homeUnitAssists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'assists',
      one: 'assist',
    );
    return '$_temp0';
  }

  @override
  String homeUnitMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'matches',
      one: 'match',
    );
    return '$_temp0';
  }

  @override
  String homeUnitVotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'votes',
      one: 'vote',
    );
    return '$_temp0';
  }

  @override
  String homeUnitCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cards',
      one: 'card',
    );
    return '$_temp0';
  }

  @override
  String homeUnitYellowCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'yellow cards',
      one: 'yellow card',
    );
    return '$_temp0';
  }

  @override
  String homeUnitRedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'red cards',
      one: 'red card',
    );
    return '$_temp0';
  }

  @override
  String get homeNoRedCards => 'No red cards';

  @override
  String get homeNoYellowCards => 'No yellow cards';

  @override
  String get homeNoCards => 'Neither yellow nor red';

  @override
  String homeCardsSplit(int yellow, int red) {
    return '$yellow yellow and $red red';
  }

  @override
  String get homeFormSeason => 'In form this season';

  @override
  String homeRankNumber(int rank) {
    return '#$rank';
  }

  @override
  String get homeRankUnit => 'in the team';

  @override
  String homeMatchesOfTeam(int total) {
    return 'Of the team\'s $total';
  }

  @override
  String homePlayerOfTheMatchTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Player of the match $count times',
      one: 'Player of the match once',
    );
    return '$_temp0';
  }

  @override
  String get homeFineBox => 'Fine box';

  @override
  String matchListToday(String date) {
    return 'Today, $date';
  }

  @override
  String matchListTomorrow(String date) {
    return 'Tomorrow, $date';
  }

  @override
  String get matchListResult => 'Result';

  @override
  String matchListMeet(String time) {
    return 'meet $time';
  }

  @override
  String matchAnswerDoneMeet(String time, String place) {
    return 'Meet at $time, $place';
  }

  @override
  String matchAnswerDoneStart(String time, String place) {
    return 'We start at $time, $place';
  }

  @override
  String get matchAnswerDoneAvailable =>
      'You will hear when the team is picked';

  @override
  String get matchAnswerDoneOut => 'The team leader can see it now';

  @override
  String get matchAnswerDoneWaitlist => 'You are on the waitlist';

  @override
  String matchAnswerDoneWaitlistPlace(int position) {
    return 'You are no. $position and move up if somebody drops out';
  }

  @override
  String get matchAnswerSaveFailed =>
      'Your answer could not be saved. Try again.';

  @override
  String get matchAnswerYesCanPlay => 'Yes, I can play';

  @override
  String get afterMatchScoreTitle => 'How did it go?';

  @override
  String afterMatchScoreMatch(String home, String away, String date) {
    return '$home v $away, $date';
  }

  @override
  String afterMatchMoreGoals(String team) {
    return 'More goals for $team';
  }

  @override
  String afterMatchFewerGoals(String team) {
    return 'Fewer goals for $team';
  }

  @override
  String afterMatchSaveScore(String score) {
    return 'Save $score';
  }

  @override
  String afterMatchProgress(int step) {
    return 'Step $step of 3';
  }

  @override
  String get afterMatchScorerTitle => 'Who scored?';

  @override
  String get afterMatchScorerHint => 'Choose the scorer, one goal at a time.';

  @override
  String get afterMatchAssistTitle => 'Who set it up?';

  @override
  String afterMatchAssistHint(String name) {
    return '$name scored. Tap who set it up.';
  }

  @override
  String afterMatchGoalOf(int number, int total) {
    return 'Goal $number of $total';
  }

  @override
  String afterMatchGoalsGiven(int given, int total) {
    return '$given of $total goals';
  }

  @override
  String afterMatchGoalWithAssist(String scorer, String assist) {
    return '$scorer, assist $assist';
  }

  @override
  String afterMatchGoalNoAssist(String scorer) {
    return '$scorer, no assist';
  }

  @override
  String afterMatchBallGiven(int number, String goal) {
    return 'Goal $number: $goal. Change the goal';
  }

  @override
  String afterMatchBallEmpty(int number) {
    return 'Goal $number has no scorer';
  }

  @override
  String afterMatchTooManyGoals(int given, int total, int extra) {
    String _temp0 = intl.Intl.pluralLogic(
      extra,
      locale: localeName,
      other: '$extra',
      one: 'one',
    );
    return '$given goals have a scorer, but you scored $total. Take $_temp0 away.';
  }

  @override
  String get afterMatchUndo => 'Undo';

  @override
  String get afterMatchLaterHint =>
      'Minutes and cards can be added afterwards.';

  @override
  String get afterMatchContinue => 'Continue';

  @override
  String afterMatchContinueUnnamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continue, $count goals without a name',
      one: 'Continue, 1 goal without a name',
    );
    return '$_temp0';
  }

  @override
  String get afterMatchNoAssist => 'No assist';

  @override
  String get afterMatchSkipAssists => 'Skip for the rest of the goals';

  @override
  String get afterMatchAskAssists => 'Ask about assists again';

  @override
  String get afterMatchRemoveGoal => 'Remove the goal';

  @override
  String get afterMatchVoteTitle => 'Player of the match?';

  @override
  String get afterMatchVoteHint =>
      'Go round the changing room. One tap is one vote.';

  @override
  String get afterMatchSkip => 'Skip';

  @override
  String afterMatchCrown(String name) {
    return 'Choose $name';
  }

  @override
  String afterMatchCrownMany(int count) {
    return 'Choose $count players';
  }

  @override
  String get afterMatchPickPlayer => 'Choose a player';

  @override
  String afterMatchAnd(String first, String second) {
    return '$first and $second';
  }

  @override
  String afterMatchWin(String opponent) {
    return 'Win against $opponent';
  }

  @override
  String afterMatchLoss(String opponent) {
    return 'Defeat to $opponent';
  }

  @override
  String afterMatchDraw(String opponent) {
    return 'Draw with $opponent';
  }

  @override
  String afterMatchWinners(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Players of the match',
      one: 'Player of the match',
    );
    return '$_temp0';
  }

  @override
  String get afterMatchGoals => 'Goals';

  @override
  String get afterMatchAssists => 'Assists';

  @override
  String get afterMatchGiveFines => 'Give fines';

  @override
  String get afterMatchDone => 'Done';

  @override
  String get afterMatchPlayersFailed =>
      'The result is saved, but the players could not be fetched. Try again.';

  @override
  String get afterMatchGoalsFailed =>
      'The goals could not be saved. Try again.';

  @override
  String get afterMatchGoalsFromOthers =>
      'Somebody else has also added goals to the match. Look them through.';

  @override
  String get afterMatchVoteFailed => 'The votes could not be saved. Try again.';

  @override
  String get afterMatchVoteFromOthers =>
      'Somebody else has already saved votes. They are shown here, and you can change them.';

  @override
  String get afterMatchLeaveTitle => 'Close without saving?';

  @override
  String get afterMatchLeaveBody => 'What you have not saved yet will be lost.';

  @override
  String get afterMatchStay => 'Stay';

  @override
  String get afterMatchLeave => 'Close';

  @override
  String matchVotesOf(int votes, int total) {
    return '$votes of $total votes';
  }

  @override
  String get matchTeamTitle => 'The team';

  @override
  String get matchTimelineEdit => 'Edit';

  @override
  String get matchTimelineEditDone => 'Done';

  @override
  String matchTimelineAssist(String name) {
    return 'Assist: $name';
  }

  @override
  String get matchTeamEmpty => 'Nobody is registered for the match.';

  @override
  String get fineYou => 'You';

  @override
  String get fineToday => 'today';

  @override
  String get fineYesterday => 'yesterday';

  @override
  String fineOwe(String amount) {
    return 'You owe $amount';
  }

  @override
  String fineUnpaidCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unpaid fines',
      one: '1 unpaid fine',
    );
    return '$_temp0';
  }

  @override
  String get finePayWithMobilePay => 'Pay with MobilePay';

  @override
  String get finePayTitle => 'Pay fines';

  @override
  String get fineUnpaid => 'Unpaid';

  @override
  String get fineTeamBox => 'The team\'s box';

  @override
  String get fineYours => 'Your fines';

  @override
  String get fineOthers => 'Others\' fines';

  @override
  String get fineOthersOwing => 'Others who still owe';

  @override
  String get fineOthersPaid => 'Everyone else has paid';

  @override
  String get fineRecent => 'Latest fines';

  @override
  String get fineRemind => 'Remind';

  @override
  String get fineReminded => 'Sent';

  @override
  String fineRemindPlayer(String name) {
    return 'Remind $name';
  }

  @override
  String get fineRemindFailed => 'The reminder could not be sent. Try again.';

  @override
  String get fineMarkPaidShort => 'Mark paid';

  @override
  String get fineShowFewer => 'Show fewer';

  @override
  String get fineAdministration => 'Administration';

  @override
  String get fineLinkTitle => 'MobilePay link';

  @override
  String get fineLinkSubtitle => 'Where fines are paid';

  @override
  String get fineLinkIntro => 'Players come here when they tap Pay.';

  @override
  String get fineLinkLabel => 'The team\'s link';

  @override
  String get fineLinkHint => 'Paste the link from MobilePay';

  @override
  String get fineLinkHelp => 'Find it in MobilePay under the team\'s Box';

  @override
  String get fineLinkWrongHost => 'The link must be from mobilepay.dk';

  @override
  String get fineLinkSave => 'Save link';

  @override
  String get fineLinkSaveFailed => 'The link could not be saved. Try again.';

  @override
  String get fineLinkSaved => 'The link is saved';

  @override
  String get fineLinkSavedBody => 'New payments go here';

  @override
  String get fineLinkBack => 'Back to the fine box';

  @override
  String get fineTypesTitle => 'Fine types';

  @override
  String get fineTypesIntro =>
      'Tap a fine to change its price. It only applies to new fines.';

  @override
  String fineTypesCount(int count, String price) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count types',
      one: '1 type',
    );
    return '$_temp0, $price';
  }

  @override
  String fineTypesPriceRange(int min, int max) {
    return '$min to $max kr.';
  }

  @override
  String get fineTypesNone => 'None yet';

  @override
  String get fineTypeNew => 'New fine type';

  @override
  String get fineTypeNameLabel => 'What is the fine for?';

  @override
  String get fineTypeNameHint => 'E.g. forgot the ball';

  @override
  String get fineTypeAdd => 'Add';

  @override
  String get fineTypePrice => 'Price in kroner';

  @override
  String get finePriceLess => '5 kroner less';

  @override
  String get finePriceMore => '5 kroner more';

  @override
  String fineTypeDeleted(String title) {
    return '$title is deleted';
  }

  @override
  String get fineTypePriceFailed => 'The price could not be saved. Try again.';

  @override
  String get fineTypeCreateFailed =>
      'The fine type could not be created. Try again.';

  @override
  String get fineTypeExists => 'That fine type already exists.';

  @override
  String get fineUndo => 'Undo';

  @override
  String get fineAdminsTitle => 'Fine admins';

  @override
  String get fineAdminsIntro =>
      'They can give fines, mark them as paid and change the MobilePay link.';

  @override
  String get fineAdminBadge => 'Fine admin';

  @override
  String get fineAdminsSaveFailed =>
      'The change could not be saved. Try again.';

  @override
  String fineNamesTwo(String first, String last) {
    return '$first and $last';
  }

  @override
  String fineNamesMore(String names, int count) {
    return '$names and $count others';
  }

  @override
  String get fineDepositSubtitle => 'Put money in the box';

  @override
  String get fineWithdrawSubtitle => 'When you spend from the box';

  @override
  String get fineSpendingTitle => 'Spending';

  @override
  String get fineSpendingSubtitle => 'What the money went to';

  @override
  String get fineSpendingEmpty => 'Nothing has been spent from the box yet.';

  @override
  String get fineGiveTitle => 'Give fines';

  @override
  String get fineGivePickFine => 'Pick a fine';

  @override
  String get fineGivePickPlayers => 'Pick players';

  @override
  String get fineGiveWho => 'Who gets it?';

  @override
  String fineGiveButton(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fines',
      one: '1 fine',
    );
    return 'Give $_temp0, $amount';
  }

  @override
  String get fineGiveAddNote => 'Add note';

  @override
  String get fineGiveFailed => 'The fines could not be given. Try again.';

  @override
  String fineGivePartlyFailed(String fines) {
    return '$fines was not given. The rest were. Try again.';
  }

  @override
  String fineGivenTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fines are given',
      one: '1 fine is given',
    );
    return '$_temp0';
  }

  @override
  String fineGivenBody(String amount) {
    return '$amount in total. The players will be told shortly.';
  }

  @override
  String get fineGiveUndoFailed =>
      'Some of the fines could not be undone. Try again.';

  @override
  String get fineDone => 'Done';

  @override
  String get fineAdminsSubtitle => 'Who can give fines';

  @override
  String get squadEditPlayer => 'Edit';

  @override
  String get startProgress => 'Progress';

  @override
  String get startShowPassword => 'Show password';

  @override
  String get startHidePassword => 'Hide password';

  @override
  String startInvitedTitle(String team) {
    return '$team has a place for you';
  }

  @override
  String get startInvitedText =>
      'Create an account and you are on the team right away.';

  @override
  String get startTakePlace => 'Take the place';

  @override
  String get startHaveAccount => 'I already have an account';

  @override
  String get startLoginTitle => 'Welcome back';

  @override
  String get startNewHere => 'New to Kopa? Create an account';

  @override
  String get startEmailHint => 'name@example.com';

  @override
  String get startNameTitle => 'What is your name?';

  @override
  String get startNameHint => 'First and last name';

  @override
  String startAccountTitle(String name) {
    return 'Hi $name. Create your login';
  }

  @override
  String get startPasswordRule => 'At least 6 characters';

  @override
  String get startChooseTitle => 'Do you already have a team?';

  @override
  String get startSearchTitle => 'Find your team';

  @override
  String get startSearchHint => 'Name of the team';

  @override
  String startTeamPlayers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players',
      one: '1 player',
    );
    return '$_temp0';
  }

  @override
  String startTeamLeaderName(String name) {
    return 'Team leader $name';
  }

  @override
  String get startPositionTitle => 'Where do you play?';

  @override
  String get startPositionHint => 'Tap your place';

  @override
  String get startSendRequest => 'Send request';

  @override
  String get startCreateTeam => 'Create the team';

  @override
  String get startEnterTeam => 'Join the team';

  @override
  String get startTeamTitle => 'What is the team called?';

  @override
  String get startTeamHint => 'Write the name of the team';

  @override
  String get startTeamFormat => 'Players on the pitch';

  @override
  String get startDbuTitle => 'Get the team from DBU';

  @override
  String get startDbuText => 'Log in with DBU and we fetch the team\'s data.';

  @override
  String get startLogoTitle => 'Give the team a badge';

  @override
  String get teamColorGreen => 'Green';

  @override
  String get teamColorBlue => 'Blue';

  @override
  String get teamColorRed => 'Red';

  @override
  String get teamColorOrange => 'Orange';

  @override
  String get teamColorYellow => 'Yellow';

  @override
  String get teamColorBlack => 'Black';

  @override
  String get teamColorCurrent => 'Current colour';

  @override
  String get teamShapeCircle => 'Circle';

  @override
  String get teamShapeSquare => 'Square';

  @override
  String get teamShapeShield => 'Shield';

  @override
  String get teamShapeRounded => 'Rounded';

  @override
  String get teamPatternSolid => 'Plain';

  @override
  String get teamPatternVertical => 'Vertical';

  @override
  String get teamPatternHorizontal => 'Horizontal';

  @override
  String get teamPatternGradient => 'Fade';

  @override
  String get startWaitTitle => 'You are almost on the team';

  @override
  String startWaitText(String leader, String team) {
    return '$leader from $team just has to say yes. We will let you know as soon as it happens.';
  }

  @override
  String startWaitTextTeam(String team) {
    return 'The team leader of $team just has to say yes. We will let you know as soon as it happens.';
  }

  @override
  String get startUndoRequest => 'Undo request';

  @override
  String get startRequestGone =>
      'Your request was not approved. Find your team again, or ask the team leader for a link.';

  @override
  String startJoinedTitle(String name) {
    return 'Welcome to the team, $name';
  }

  @override
  String startFirstMatch(String day, String opponent, String time) {
    return 'Your first match is $day against $opponent. Meet at $time.';
  }

  @override
  String startFirstMatchKickOff(String day, String opponent, String time) {
    return 'Your first match is $day against $opponent. Kick-off at $time.';
  }

  @override
  String get startNoMatchYet =>
      'The team\'s matches show up in Kopa as soon as they are added.';

  @override
  String get startGoToTeam => 'Go to the team';

  @override
  String get startShareTitle => 'Your shirt is ready';

  @override
  String startShareText(String team) {
    return 'Share the link and $team will fill the other pegs.';
  }

  @override
  String get matchTeamYou => 'You';

  @override
  String get matchTeamFull => 'Full';

  @override
  String get matchTeamLeadersOnly => 'Only leaders see this';

  @override
  String matchTeamSignedUpCount(int count) {
    return '$count signed up';
  }

  @override
  String matchTeamPlaces(int count, int max) {
    return '$count of $max places';
  }

  @override
  String get matchTeamPick => 'Pick team';

  @override
  String get matchTeamEdit => 'Edit team';

  @override
  String get matchTeamShow => 'Show everyone';

  @override
  String get matchTeamNobodyYet => 'Nobody is in yet.';

  @override
  String get matchTeamNudge => 'Nudge';

  @override
  String get matchTeamNudgeLabel => 'Nudge those who have not answered';

  @override
  String get matchTeamNudged => 'Sent';

  @override
  String get matchTeamNudgeFailed => 'The nudge could not be sent. Try again.';

  @override
  String matchTeamRowNames(String label, String names) {
    return '$label: $names';
  }

  @override
  String get pickTeamSelected => 'picked';

  @override
  String pickTeamOf(int count) {
    return 'of $count available';
  }

  @override
  String get pickTeamClear => 'Remove all';

  @override
  String pickTeamCannot(String names) {
    return 'Cannot be picked: $names';
  }

  @override
  String pickTeamNoAnswer(String name) {
    return '$name (no answer)';
  }

  @override
  String pickTeamDeclined(String name) {
    return '$name (not coming)';
  }

  @override
  String get pickTeamOtherLine => 'No position';

  @override
  String pickTeamAdd(String name) {
    return 'Pick $name';
  }

  @override
  String pickTeamRemove(String name) {
    return 'Remove $name';
  }

  @override
  String get pickTeamShow => 'Show the team to everyone';

  @override
  String get pickTeamShowOn => 'Everyone is notified when you save';

  @override
  String get pickTeamShowAlready => 'Everyone can see the team';

  @override
  String get pickTeamShowOff => 'Only leaders can see the whole team';

  @override
  String pickTeamSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save $count players',
      one: 'Save 1 player',
    );
    return '$_temp0';
  }

  @override
  String get pickTeamSaveNone => 'Choose at least one';

  @override
  String get pickTeamNobody => 'Nobody is available yet.';

  @override
  String get pickTeamFailed => 'The team could not be saved. Try again.';

  @override
  String get pickTeamUnsaved => 'You have not saved the team';

  @override
  String get matchTasksWhenPicked => 'When the team is picked';

  @override
  String get matchLineupTitle => 'Line-up';

  @override
  String get matchLineupPickFirst => 'Pick the team first';

  @override
  String get matchLineupWaitingTeam => 'Waiting for the team';

  @override
  String get matchLineupNone => 'No line-up yet';

  @override
  String matchLineupBench(String names) {
    return 'On the bench: $names';
  }

  @override
  String get matchMenuEditLineup => 'Edit line-up';

  @override
  String get matchMenuShowLineup => 'Show line-up to everyone';

  @override
  String get matchMenuHideLineup => 'Hide line-up';

  @override
  String get matchMenuHideTeam => 'Hide team';

  @override
  String get matchMenuClose => 'Close the menu';

  @override
  String get uiYellowCards => 'Yellow cards';

  @override
  String get uiRedCards => 'Red cards';

  @override
  String get matchEnterResult => 'Enter';

  @override
  String get matchRegisterResult => 'Register match result';

  @override
  String pickTeamWithdrew(String names) {
    return '$names can no longer play and is not on the team.';
  }

  @override
  String get fineBoxDepositFailed => 'The deposit was not saved. Try again.';
}
