// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Danish (`da`).
class AppLocalizationsDa extends AppLocalizations {
  AppLocalizationsDa([String locale = 'da']) : super(locale);

  @override
  String get onboardingCreateTeamCardTitle => 'Nej, opret et nyt';

  @override
  String get onboardingCreateTeamCardBody =>
      'Du bliver holdleder og inviterer spillerne.';

  @override
  String get onboardingJoinTeamCardTitle => 'Ja, find mit hold';

  @override
  String get onboardingJoinTeamCardBody => 'Holdlederen lukker dig ind.';

  @override
  String get onboardingInviteLinkHint =>
      'Har du fået et invitationslink? Åbn det, så kommer du direkte ind på holdet.';

  @override
  String get onboardingPlayer => 'Spiller';

  @override
  String get onboardingTeamLeader => 'Holdleder';

  @override
  String get loginForgotPassword => 'Glemt adgangskode?';

  @override
  String get forgotPasswordTitle => 'Glemt adgangskode';

  @override
  String get forgotPasswordInstructions =>
      'Skriv din e-mailadresse, så sender vi dig en kode til at nulstille din adgangskode.';

  @override
  String get forgotPasswordCodeInstructions =>
      'Indtast den 6-cifrede kode, vi har sendt til din e-mail.';

  @override
  String get forgotPasswordEmail => 'E-mail';

  @override
  String get forgotPasswordEmailRequired => 'Indtast din e-mailadresse.';

  @override
  String get forgotPasswordEmailInvalid => 'Indtast en gyldig e-mailadresse.';

  @override
  String get forgotPasswordCode => '6-cifret kode';

  @override
  String get forgotPasswordCodeLength => 'Koden skal være 6 cifre.';

  @override
  String get forgotPasswordResend => 'Send koden igen';

  @override
  String get forgotPasswordVerify => 'Bekræft kode';

  @override
  String get forgotPasswordSendCode => 'Send kode';

  @override
  String get resetCodeSent =>
      'Hvis kontoen findes, har vi sendt en kode. Tjek din indbakke.';

  @override
  String get resetRequestFailed =>
      'Koden kunne ikke sendes lige nu. Prøv igen.';

  @override
  String get resetCodeInvalid => 'Koden er ugyldig eller udløbet. Prøv igen.';

  @override
  String get resetPasswordTitle => 'Vælg en ny adgangskode';

  @override
  String get resetPasswordNewPassword => 'Ny adgangskode';

  @override
  String get resetPasswordConfirm => 'Bekræft adgangskode';

  @override
  String get resetPasswordMinimumLength =>
      'Adgangskoden skal være mindst 8 tegn.';

  @override
  String get resetPasswordMismatch => 'Adgangskoderne er ikke ens.';

  @override
  String get resetPasswordSave => 'Gem adgangskode';

  @override
  String get resetPasswordFailed =>
      'Adgangskoden kunne ikke ændres. Koden kan være udløbet. Prøv igen.';

  @override
  String get homeAttendanceGoing => 'Du er tilmeldt';

  @override
  String get homeAttendanceDeclined => 'Afbud registreret';

  @override
  String get homeAttendanceYes => 'Ja, jeg kommer';

  @override
  String get homeAttendanceNo => 'Nej';

  @override
  String get homeAttendanceChange => 'Ændr dit svar';

  @override
  String get matchDetailsDecisionTitle => 'Beslutning';

  @override
  String get matchDetailsDecisionPending =>
      'Du er tilmeldt, men din udtagelse afventer stadig.';

  @override
  String get matchDetailsRsvpRegistered => 'Tilmeldt';

  @override
  String get matchDetailsRsvpDeclineAction => 'Meld afbud';

  @override
  String get matchDetailsRsvpDeclined => 'Ikke tilmeldt';

  @override
  String get teamRsvpSelectionModeLabel => 'Tilmeldingsmetode';

  @override
  String get teamRsvpSelectionModeDescription =>
      'Vælg om spillere automatisk er med, eller om holdlederen vælger blandt dem, der melder sig.';

  @override
  String get teamRsvpFirstComeOption => 'Først til mølle';

  @override
  String get teamRsvpLeaderOption => 'Holdlederen vælger';

  @override
  String get teamRsvpSelectionSave => 'Gem tilmeldingsmetode';

  @override
  String get teamRsvpSelectionSaving => 'Gemmer tilmeldingsmetode...';

  @override
  String get teamRsvpSelectionSaved => 'Tilmeldingsmetoden er gemt.';

  @override
  String get teamSettingsOwnerOnly =>
      'Kun en holdleder eller administrator kan ændre holdindstillinger.';

  @override
  String get matchScoreHome => 'Hjemme';

  @override
  String get matchScoreAway => 'Ude';

  @override
  String get matchScoreHelp => 'Indtast slutresultatet for hvert hold.';

  @override
  String get matchScoreSaveFailed => 'Resultatet kunne ikke gemmes. Prøv igen.';

  @override
  String get onboardingTitle => 'Kom i gang med Kopa';

  @override
  String get onboardingTeamName => 'Holdnavn';

  @override
  String get onboardingManual => 'Manuelt';

  @override
  String get onboardingDbu => 'DBU';

  @override
  String get onboardingContinue => 'Fortsæt';

  @override
  String get onboardingCreate => 'Opret';

  @override
  String get onboardingRequestJoin => 'Anmod om adgang';

  @override
  String get onboardingWaitingTitle => 'Til Rådighed';

  @override
  String get onboardingWaitingBody =>
      'Din anmodning er sendt til holdets administratorer.';

  @override
  String get onboardingCancel => 'Annuller';

  @override
  String get onboardingPlayers => 'Spillere';

  @override
  String get onboardingMatches => 'Kampe';

  @override
  String get onboardingNoResults =>
      'Vi fandt ikke holdet. Prøv et kortere navn, eller spørg holdlederen om et link.';

  @override
  String get onboardingFailure => 'Noget gik galt';

  @override
  String get externalPlayerTitle => 'Tilføj lånespiller';

  @override
  String get externalPlayerNameHint => 'Navn på spiller';

  @override
  String get externalPlayerAdd => 'Tilføj';

  @override
  String get externalPlayerCancel => 'Annuller';

  @override
  String get externalPlayerCreateButton => 'Opret lånespiller';

  @override
  String get externalPlayerAddFailed =>
      'Lånespilleren kunne ikke tilføjes. Prøv igen.';

  @override
  String get matchDelete => 'Slet kamp';

  @override
  String get matchEventDelete => 'Slet hændelse';

  @override
  String get matchEventReorderTooltip => 'Træk for at ændre rækkefølgen';

  @override
  String get matchEventReorderFailed =>
      'Rækkefølgen kunne ikke gemmes. Prøv igen.';

  @override
  String get externalPlayerDelete => 'Slet lånespiller';

  @override
  String get matchDeleteConfirmation => 'Dette kan ikke fortrydes.';

  @override
  String get matchDeleteFailed => 'Kunne ikke slette. Prøv igen.';

  @override
  String get externalPlayerDeleteInUse =>
      'Lånespilleren bruges i kampbegivenheder eller MOTM. Fjern dem først.';

  @override
  String get matchPollLoadPlayersFailed =>
      'Kunne ikke hente spillere til afstemningen. Prøv igen.';

  @override
  String get matchPollUnknownPlayer => 'Ukendt spiller';

  @override
  String get matchTimelineHalftime => 'Pause';

  @override
  String get matchTimelineGoal => 'Mål';

  @override
  String get matchTimelineSubstitution => 'Udskiftning';

  @override
  String get matchResultReminderTitle => 'Indtast kampens resultat';

  @override
  String get commonCancel => 'Annuller';

  @override
  String get maintenanceMessage =>
      'Kopa er under vedligeholdelse og vil snart være klar igen.';

  @override
  String get commonDelete => 'Slet';

  @override
  String get commonOk => 'OK';

  @override
  String get lineupVisibilityRevealMessage =>
      'Holdet får besked og kan se holdopstillingen.';

  @override
  String get lineupVisibilityRevealConfirm => 'OK, forstået';

  @override
  String get lineupVisibilityRevealCancel => 'Afbryd';

  @override
  String get lineupUnsavedChangesTitle => 'Du har ikke gemt holdopstillingen';

  @override
  String get lineupUnsavedChangesMessage =>
      'Vil du gemme dine ændringer, før du forlader siden?';

  @override
  String get lineupUnsavedChangesSave => 'Gem';

  @override
  String get lineupUnsavedChangesDiscard => 'Gem ikke';

  @override
  String get fineTypeDeleteFailureTitle => 'Kunne ikke slette bødetype';

  @override
  String get fineTypeDeleteInUseMessage =>
      'Denne bødetype bruges allerede af eksisterende bøder.';

  @override
  String get teamLogoEditButton => 'Ændre hold logo';

  @override
  String get teamLogoEditTitle => 'Ændre hold logo';

  @override
  String get teamLogoBackgroundColor => 'Baggrundsfarve';

  @override
  String get teamLogoShape => 'Form';

  @override
  String get teamLogoPattern => 'Mønster';

  @override
  String get teamLogoSave => 'Gem logo';

  @override
  String get teamLogoSaveFailure => 'Kunne ikke gemme holdlogoet.';

  @override
  String get matchPollTitle => 'Kampens spiller';

  @override
  String matchPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stemmer',
      one: '1 stemme',
    );
    return '$_temp0';
  }

  @override
  String get matchPollEdit => 'Rediger afstemning';

  @override
  String get matchPollShowAllVotes => 'Se alle stemmer';

  @override
  String get matchPollHideVotes => 'Skjul stemmer';

  @override
  String get matchPollCreateTitle => 'Tilføj afstemning';

  @override
  String get matchPollEditTitle => 'Rediger afstemning';

  @override
  String get matchPollCreateAction => 'Opret afstemning';

  @override
  String get matchPollSaveAction => 'Gem ændringer';

  @override
  String get matchPollCreating => 'Opretter...';

  @override
  String get matchPollSaving => 'Gemmer...';

  @override
  String get matchPollErrorTitle => 'Fejl';

  @override
  String get eventCreateTitle => 'Opret begivenhed';

  @override
  String get eventCreateMatch => 'Opret kamp';

  @override
  String get eventCreateTraining => 'Opret træning';

  @override
  String get eventTypeMatch => 'Kamp';

  @override
  String get eventTypeTraining => 'Træning';

  @override
  String get eventTraining => 'Træning';

  @override
  String get eventTrainingCategory => 'Kategori';

  @override
  String get eventTrainingCategoryHint => 'Fx pasninger, øvelser eller forsvar';

  @override
  String get eventCreateChoose => 'Hvad vil du oprette?';

  @override
  String get eventOpenMatch => 'Åbn kamp';

  @override
  String get eventOpenTraining => 'Åbn træning';

  @override
  String get eventTrainingTime => 'Træningstid';

  @override
  String get eventCreateTrainingLocationHint => 'Fx træningsbanen';

  @override
  String get eventCreateTrainingMissingFields =>
      'Udfyld lokation og vælg dato og tid.';

  @override
  String get eventCreateTrainingFailed => 'Kunne ikke oprette træningen.';

  @override
  String get eventCreateMatchFailed => 'Kunne ikke oprette kampen.';

  @override
  String get eventCreateFailed => 'Begivenheden kunne ikke oprettes.';

  @override
  String get eventRsvpFailed =>
      'Kunne ikke opdatere din tilmelding. Prøv igen.';

  @override
  String get eventEditTraining => 'Rediger træning';

  @override
  String get eventEditTrainingAction => 'Rediger træning';

  @override
  String get eventDeleteTraining => 'Slet træning';

  @override
  String get eventSaveTraining => 'Gem';

  @override
  String get eventCreateAction => 'Opret';

  @override
  String get eventSelectDateTime => 'Vælg dato og tid';

  @override
  String get eventRepeatWeekly => 'Gentag hver uge';

  @override
  String get eventRepeatWeekdays => 'Vælg ugedage og tidspunkter';

  @override
  String get eventRepeatUntil => 'Gentag indtil';

  @override
  String get eventRepeatUntilHint => 'Vælg slutdato';

  @override
  String get eventRepeatMissingWeekday =>
      'Vælg mindst én ugedag for gentagelsen.';

  @override
  String get eventRepeatMissingEndDate =>
      'Vælg, hvornår gentagelsen skal stoppe.';

  @override
  String get eventRepeatEndBeforeStart =>
      'Slutdatoen skal være samme dag eller senere end startdatoen.';

  @override
  String get eventRepeatTooMany =>
      'Gentagelsen giver for mange træninger. Vælg en tidligere slutdato.';

  @override
  String get eventUpdateTrainingFailed =>
      'Kunne ikke gemme ændringerne til træningen.';

  @override
  String get eventWeekdayMonday => 'Mandag';

  @override
  String get eventWeekdayTuesday => 'Tirsdag';

  @override
  String get eventWeekdayWednesday => 'Onsdag';

  @override
  String get eventWeekdayThursday => 'Torsdag';

  @override
  String get eventWeekdayFriday => 'Fredag';

  @override
  String get eventWeekdaySaturday => 'Lørdag';

  @override
  String get eventWeekdaySunday => 'Søndag';

  @override
  String get matchPollNoParticipants =>
      'Ingen deltagere registreret til kampen. Opdatér tilmeldingerne for at oprette en afstemning.';

  @override
  String get matchEventPlayer => 'Spiller';

  @override
  String get matchEventScorer => 'Målscorer';

  @override
  String get matchEventPlayerIn => 'Spiller ind';

  @override
  String get matchEventPlayerOut => 'Spiller ud';

  @override
  String get matchEventShooter => 'Skytte';

  @override
  String get matchEventAssist => 'Assist (valgfrit)';

  @override
  String get matchEventYellowCard => 'Gult kort';

  @override
  String get matchEventRedCard => 'Rødt kort';

  @override
  String get matchEventPenalty => 'Straffespark';

  @override
  String get matchEventSaveFailed =>
      'Hændelserne kunne ikke gemmes. Prøv igen.';

  @override
  String get matchEventTimelineTitle => 'Kampforløb';

  @override
  String get matchEventEmptyTitle => 'Ingen hændelser endnu';

  @override
  String get matchEventEmptyDescription =>
      'Tilføj mål, kort og udskiftninger. Minut er valgfrit.';

  @override
  String get matchEventAddAction => '+ Tilføj hændelse';

  @override
  String matchEventPlayerOff(String playerName) {
    return 'Ud: $playerName';
  }

  @override
  String get mobilePayBoxMissing => 'MobilePay Box mangler';

  @override
  String get mobilePayBoxOwnerRequired =>
      'Holdlederen skal først tilføje betalingslinket til holdets MobilePay Box.';

  @override
  String get mobilePayBoxAdd => 'Tilføj Box-link';

  @override
  String get mobilePayBoxInvalid =>
      'Indsæt det fulde betalingslink til MobilePay Box. Et kort nummer som 5289PN er ikke nok.';

  @override
  String get mobilePayOpenFailed =>
      'MobilePay kunne ikke åbnes. Kontrollér, at appen er installeret, og prøv igen.';

  @override
  String get mobilePayBoxLinkRequired =>
      'Denne Box har et kort nummer i stedet for et betalingslink. Bed holdlederen om at redigere Boxen og indsætte det delte betalingslink.';

  @override
  String get mobilePayGoToBox => 'Gå til MobilePay Box';

  @override
  String mobilePayAmount(int amount) {
    return 'Betal $amount kr. med MobilePay';
  }

  @override
  String get matchRsvpQuestion => 'Kommer du?';

  @override
  String get matchRsvpConfirmed => 'Du er tilmeldt kampen';

  @override
  String get matchRsvpTrainingConfirmed => 'Du er tilmeldt træningen';

  @override
  String get matchRsvpDeclinedMessage => 'Du har meldt afbud';

  @override
  String get matchRsvpCancel => 'Meld afbud';

  @override
  String get matchActionsMore => 'Kampindstillinger';

  @override
  String get matchActionsEditResult => 'Rediger kampresultat';

  @override
  String get matchFabEnterResult => 'Indtast kampresultat';

  @override
  String get onboardingExit => 'Forlad tilmelding og log ud';

  @override
  String get teamRoleEdit => 'Skift rolle på holdet';

  @override
  String get teamRoleSaveFailed => 'Kunne ikke ændre rollen. Prøv igen.';

  @override
  String get teamRemoveMember => 'Fjern fra holdet';

  @override
  String get teamRemoveMemberAction => 'Fjern';

  @override
  String teamRemoveMemberConfirm(String name) {
    return 'Fjern $name fra holdet? Bøder og statistik bliver gemt, men tilmeldinger til kommende kampe slettes.';
  }

  @override
  String get teamRemoveMemberFailed =>
      'Spilleren kunne ikke fjernes. Prøv igen.';

  @override
  String get teamRoleLastLeader =>
      'Udpeg en anden holdleder, før du skifter til spiller.';

  @override
  String get teamSquadTitle => 'Truppen';

  @override
  String get teamSquadEmpty => 'Ingen spillere fundet.';

  @override
  String get teamSquadLoadFailed =>
      'Kunne ikke hente truppen. Tryk for at prøve igen.';

  @override
  String get standingsPlayedShort => 'K';

  @override
  String get standingsWonShort => 'V';

  @override
  String get standingsDrawnShort => 'U';

  @override
  String get standingsLostShort => 'T';

  @override
  String get standingsGoalsShort => 'M';

  @override
  String get standingsPointsShort => 'P';

  @override
  String get loginServerUnreachable =>
      'Kunne ikke få forbindelse til Kopa. Tjek din forbindelse, og prøv igen.';

  @override
  String get homeCountdownHourUnit => 't';

  @override
  String teamSquadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spillere i truppen',
      one: '1 spiller i truppen',
    );
    return '$_temp0';
  }

  @override
  String get fineBoxTitle => 'Bødekassen';

  @override
  String get fineBoxOutstanding => 'Udestående';

  @override
  String get fineBoxGiveFine => 'Giv bøde';

  @override
  String get fineBoxDeposit => 'Indbetal';

  @override
  String get fineBoxRecentEmpty => 'Ingen bøder tildelt endnu.';

  @override
  String get fineBoxCatalogTitle => 'Bødekatalog';

  @override
  String get fineBoxCatalogEmpty => 'Ingen bødetyper endnu. Opret den første.';

  @override
  String fineBoxCatalogCount(int count) {
    return '$count typer';
  }

  @override
  String get fineBoxDebtFreeTitle => 'Gældfri!';

  @override
  String get fineBoxDebtFreeBody =>
      'Du har ingen ubetalte bøder. Bliv ved sådan.';

  @override
  String get fineBoxStatFines => 'Bøder';

  @override
  String get fineBoxStatPaid => 'Betalt';

  @override
  String get fineBoxMarkCashPaid => 'Eller markér som kontant betalt';

  @override
  String get matchTasksTitle => 'Opgaver';

  @override
  String get matchTasksNoAssignee => 'Ingen valgt endnu';

  @override
  String get matchTasksNextInLine => 'Næste i køen';

  @override
  String get matchTasksOneOffBadge => 'Kun denne kamp';

  @override
  String get matchTasksAddOneOff => 'Tilføj opgave til kampen';

  @override
  String get matchTasksNameLabel => 'Opgavens navn';

  @override
  String get matchTasksOneOffNameHint => 'Fx bolde eller vand';

  @override
  String get matchTasksPickResponsible => 'Hvem er ansvarlig?';

  @override
  String get matchTasksNobodyYet => 'Vælg senere';

  @override
  String get matchTasksSelectedTag => 'Udtaget';

  @override
  String get matchTasksNotSelected => 'Ikke udtaget';

  @override
  String get matchTasksChangeResponsible =>
      'Tryk på en spiller for at give opgaven videre.';

  @override
  String get matchTasksQueueTitle => 'Køen';

  @override
  String get matchTasksCreateConfirm => 'Opret';

  @override
  String get matchTasksCancel => 'Annuller';

  @override
  String get matchTasksSave => 'Gem';

  @override
  String get matchTasksDelete => 'Slet opgave';

  @override
  String matchTasksDeleteConfirm(String task) {
    return 'Slet $task? Køen bliver også slettet.';
  }

  @override
  String matchTasksDeleteOneOffConfirm(String task) {
    return 'Slet $task fra kampen?';
  }

  @override
  String get matchTasksReset => 'Nulstil kø';

  @override
  String get matchTasksResetConfirm =>
      'Nulstil køen til den rækkefølge spillerne kom på holdet?';

  @override
  String get matchTasksError => 'Opgaven kunne ikke opdateres. Prøv igen.';

  @override
  String get matchTasksEmptyLeader =>
      'Ingen opgaver endnu. Opret faste opgaver som øl og vasketøj under holdindstillingerne.';

  @override
  String get matchTasksManage => 'Faste opgaver';

  @override
  String get teamTasksTitle => 'Opgaver til kampe';

  @override
  String get teamTasksIntro =>
      'Faste opgaver går på skift ved hver kamp. Den øverste spiller i køen, der er udtaget, får opgaven og rykker bagerst, når kampen er spillet. Ingen skal krydse noget af. Tog en anden opgaven, så vælg dem på kampen: de rykker bagerst, og den, der skulle have haft den, står forrest næste gang.';

  @override
  String get teamTasksEmpty =>
      'Ingen faste opgaver endnu. Opret fx øl, vasketøj eller godteposen.';

  @override
  String get teamTasksCreate => 'Ny fast opgave';

  @override
  String get teamTasksNameHint => 'Fx øl eller vasketøj';

  @override
  String get teamTasksRename => 'Omdøb';

  @override
  String get teamTasksQueueHint => 'Træk i håndtaget for at ændre rækkefølgen.';

  @override
  String teamTasksPlayers(int count) {
    return '$count spillere i køen';
  }

  @override
  String get teamRoleFineAdmin => 'Bødeansvarlig';

  @override
  String get teamRoleMakeFineAdmin => 'Gør til bødeansvarlig';

  @override
  String get teamRoleRemoveFineAdmin => 'Fjern som bødeansvarlig';

  @override
  String get teamRoleStopPlaying => 'Spiller ikke kampe';

  @override
  String get teamRoleStartPlaying => 'Spiller også kampe';

  @override
  String get teamRoleNotPlaying => 'Spiller ikke';

  @override
  String get fineBoxWithdraw => 'Hæv';

  @override
  String get fineBoxWithdrawTitle => 'Hæv fra bødekassen';

  @override
  String fineBoxWithdrawIntro(int amount) {
    return 'Registrér hvor meget du har taget fra kassen. Der er $amount kr. i kassen nu.';
  }

  @override
  String get fineBoxWithdrawAmountHint => 'Beløb';

  @override
  String get fineBoxWithdrawNoteHint => 'Hvad gik pengene til? (valgfrit)';

  @override
  String get fineBoxWithdrawSave => 'Registrér hævning';

  @override
  String get fineBoxWithdrawInvalidAmount =>
      'Indtast et beløb større end 0 kr.';

  @override
  String get fineBoxWithdrawTooMuch => 'Der er ikke så mange penge i kassen.';

  @override
  String get fineBoxWithdrawFailed =>
      'Kunne ikke registrere hævningen. Prøv igen.';

  @override
  String get fineBoxWithdrawalNoNote => 'Hævning';

  @override
  String get fineBoxWithdrawalUnknownUser => 'Tidligere spiller';

  @override
  String mobilePayPaidTitle(int amount) {
    return 'Har du betalt $amount kr.?';
  }

  @override
  String get mobilePayPaidBody =>
      'Vi kan ikke se MobilePay-betalinger i Kopa. Svarer du ja, bliver de valgte bøder markeret som betalt.';

  @override
  String get mobilePayPaidYes => 'Ja';

  @override
  String get mobilePayPaidNo => 'Nej';

  @override
  String get mobilePayPaidSaveFailed =>
      'Din betaling kunne ikke gemmes. Prøv igen.';

  @override
  String get fineBoxSeeAll => 'Se alle';

  @override
  String get fineBoxAllFinesTitle => 'Alle bøder';

  @override
  String get fineBoxDeleteFine => 'Slet bøde';

  @override
  String get fineBoxDeleteCancel => 'Annuller';

  @override
  String get fineBoxDeleteFailed => 'Bøden kunne ikke slettes. Prøv igen.';

  @override
  String fineBoxPlayerFineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bøder',
      one: '1 bøde',
    );
    return '$_temp0';
  }

  @override
  String fineBoxDeleteFineBody(String fine, String name) {
    return 'Vil du slette $fine til $name? Det kan ikke fortrydes.';
  }

  @override
  String get navHome => 'Hjem';

  @override
  String get navMatches => 'Kampe';

  @override
  String get navStatistics => 'Statistik';

  @override
  String get navSquad => 'Truppen';

  @override
  String get navFineBox => 'Bødekasse';

  @override
  String get uiChooseDbuTeam => 'Vælg DBU-hold';

  @override
  String uiDbuNoCurrentProgram(String team) {
    return 'Vi kunne ikke finde et aktuelt kampprogram for $team hos DBU. Det er sandsynligvis ikke offentliggjort endnu – prøv igen, når DBU har lagt det ud.';
  }

  @override
  String get uiDbuIsThisYourTeam => 'Er det jeres hold?';

  @override
  String get uiDbuImportThisTeam => 'Ja, importér';

  @override
  String get uiDbuNotOurTeam => 'Nej, find holdet selv';

  @override
  String get uiDbuTeamNotListed => 'Vores hold er ikke på listen';

  @override
  String get uiDbuFindTeamYourself => 'Find holdet selv';

  @override
  String get uiDbuNoCurrentProgramTitle => 'Intet kampprogram fundet';

  @override
  String get uiDbuTeamSearchTitle => 'Find jeres hold';

  @override
  String get uiDbuClubSearchHint => 'Søg efter klub';

  @override
  String get uiDbuPoolFilterHint =>
      'Søg i rækker, fx \"serie 3\" eller \"U16\"';

  @override
  String get uiDbuChangeClub => 'Skift klub';

  @override
  String get uiDbuNoClubsFound => 'Ingen klubber fundet';

  @override
  String get uiDbuNoPoolsMatch => 'Ingen rækker matcher søgningen';

  @override
  String uiDbuClubHasNoPools(String club) {
    return '$club har ingen aktuelle rækker hos DBU.';
  }

  @override
  String get uiDbuPoolSearchFooter =>
      'Kan I ikke finde jeres hold, har DBU sandsynligvis ikke offentliggjort programmet endnu.';

  @override
  String get uiDbuLookupFailed => 'Kunne ikke hente data fra DBU. Prøv igen.';

  @override
  String get uiDbuRetry => 'Prøv igen';

  @override
  String get uiCancel => 'Annullér';

  @override
  String get uiCouldNotFetchTheInviteLink =>
      'Kunne ikke hente invitationslink.';

  @override
  String uiJoinOnKopa(Object a, Object b) {
    return 'Join $a på Kopa: $b';
  }

  @override
  String get uiCouldNotSaveThePositionTry =>
      'Kunne ikke gemme positionen. Prøv igen.';

  @override
  String get uiContinueToKopa => 'Fortsæt til Kopa';

  @override
  String get ui7ASide => '7-mand';

  @override
  String get ui11ASide => '11-mand';

  @override
  String get uiShareLink => 'Del link';

  @override
  String get uiBack => 'Tilbage';

  @override
  String get uiDbuConnected => 'DBU forbundet';

  @override
  String get uiTeamDataHasBeenImported => 'Holddata er importeret';

  @override
  String get uiCouldNotValidateTheInvitation =>
      'Kunne ikke validere invitation';

  @override
  String get uiNetworkError => 'Netværksfejl';

  @override
  String get uiNotLoggedIn => 'Ikke logget ind';

  @override
  String get uiCouldNotJoinTheTeam => 'Kunne ikke tilmelde holdet';

  @override
  String get uiCouldNotFetchTheCode => 'Kunne ikke hente kode';

  @override
  String get uiCouldNotRotateTheCode => 'Kunne ikke rotere kode';

  @override
  String get uiCouldNotCreateTheTeam => 'Kunne ikke oprette holdet';

  @override
  String get uiCouldNotSearchForTeams => 'Kunne ikke søge efter hold';

  @override
  String get uiCouldNotSendTheRequest => 'Kunne ikke sende anmodning';

  @override
  String get uiCouldNotFetchTheRequest => 'Kunne ikke hente anmodning';

  @override
  String get uiCouldNotFetchTheRequests => 'Kunne ikke hente anmodninger';

  @override
  String get uiCouldNotProcessTheRequest => 'Kunne ikke behandle anmodning';

  @override
  String get uiCouldNotCancelTheRequest => 'Kunne ikke annullere anmodning';

  @override
  String get uiInvalidInvitation => 'Ugyldig invitation';

  @override
  String get uiSomethingWentWrongPleaseTryAgain =>
      'Der skete en fejl. Prøv venligst igen senere.';

  @override
  String get uiTime => 'Tidspunkt';

  @override
  String get uiLocation => 'Lokation';

  @override
  String get uiNotes => 'Noter';

  @override
  String get uiNoResponse => 'Mangler svar';

  @override
  String get uiDeclined => 'Frameldt';

  @override
  String get uiCouldNotChangeTheVisibilityTry =>
      'Kunne ikke ændre synligheden. Prøv igen.';

  @override
  String uiReject(Object a) {
    return 'Afvis $a';
  }

  @override
  String uiApprove(Object a) {
    return 'Godkend $a';
  }

  @override
  String get uiNoPlayersAreAwaitingApproval =>
      'Ingen spillere afventer godkendelse.';

  @override
  String get uiCouldNotSaveTheLineupTry =>
      'Kunne ikke gemme holdopstillingen. Prøv igen.';

  @override
  String get uiChoosePlayer => 'Vælg spiller';

  @override
  String uiEditFormation(Object a) {
    return 'Rediger formation ($a)';
  }

  @override
  String uiMovePlayerReleaseToPlace(Object a) {
    return 'Flyt spiller: Slip for at placere $a';
  }

  @override
  String uiBenchPlayers(Object a) {
    return 'Bænken ($a spillere)';
  }

  @override
  String get uiNoPlayersOnTheBench => 'Ingen spillere på bænken';

  @override
  String get uiHoldAPlayerAndDragTo =>
      'Hold på en spiller og træk for at bytte plads';

  @override
  String get uiChooseFormation => 'Vælg formation';

  @override
  String get uiChooseTheFormationThatSuitsYour =>
      'Vælg formationen der passer bedst til jeres næste kamp';

  @override
  String uiFormation(Object a) {
    return 'Formation $a';
  }

  @override
  String get uiGk => 'MM';

  @override
  String get uiStandard7ASide => 'Standard 7-mands';

  @override
  String get uiDefensiveBalance => 'Defensiv balance';

  @override
  String get uiSymmetricControl => 'Symmetrisk kontrol';

  @override
  String get uiAttackingWidth => 'Offensiv bredde';

  @override
  String get uiClassicBalance => 'Klassisk balance';

  @override
  String get uiMidfieldControl => 'Midtbanekontrol';

  @override
  String get uiControlledPressing => 'Kontrolleret pres';

  @override
  String get uiCustomLineup => 'Tilpasset opstilling';

  @override
  String get uiSettings => 'Indstillinger';

  @override
  String get uiImportMatchSchedule => 'Importér kampprogram';

  @override
  String get uiFetchingLink => 'Henter link...';

  @override
  String get uiShareKopa => 'Del Kopa';

  @override
  String get uiTeamTools => 'Holdværktøjer';

  @override
  String get uiApproveNewPlayers => 'Godkend nye spillere';

  @override
  String get uiSyncingStandings => 'Synkroniserer stilling...';

  @override
  String get uiSyncStandingsFromDbu => 'Synkroniser stilling fra DBU';

  @override
  String get uiDefaultMeetingTime => 'Standard mødetid';

  @override
  String get uiSavingMeetingTime => 'Gemmer mødetid...';

  @override
  String get uiSaveMeetingTime => 'Gem mødetid';

  @override
  String get uiLoggingOut => 'Logger ud...';

  @override
  String get uiLogOut => 'Log ud';

  @override
  String get uiCouldNotLogOut => 'Kunne ikke logge ud.';

  @override
  String get uiYouMustBeOnATeam => 'Du skal være på et hold for at dele Kopa.';

  @override
  String get uiCouldNotShareKopa => 'Kunne ikke dele Kopa.';

  @override
  String get uiOnlyTheTeamLeaderCanChange =>
      'Kun holdlederen kan ændre mødetid.';

  @override
  String uiTheDefaultMeetingTimeIsSet(Object a) {
    return 'Standard mødetid er sat til $a.';
  }

  @override
  String get uiNoDefault => 'Ingen standard';

  @override
  String uiMinBeforeKickoff(Object a) {
    return '$a min før kampstart';
  }

  @override
  String uiStandingsAndPoolTeamsAreSynced(Object a) {
    return 'Stilling og puljehold er synkroniseret ($a hold).';
  }

  @override
  String uiFines(Object a) {
    return 'Bøder - $a';
  }

  @override
  String get uiUserNotLoggedIn => 'Bruger ikke logget ind';

  @override
  String get uiCouldNotFetchDashboardData => 'Kunne ikke hente dashboard data';

  @override
  String get uiCalendar => 'Kalender';

  @override
  String get uiProfile => 'Profil';

  @override
  String get uiTeam => 'Hold';

  @override
  String get uiLatestMatch => 'Seneste kamp';

  @override
  String get uiStandings => 'Stilling';

  @override
  String get uiANewSeasonHasStartedAnd =>
      'Ny sæson er startet, og kampprogrammet er importeret.';

  @override
  String get uiTheMatchScheduleHasBeenUpdated => 'Kampprogrammet er opdateret.';

  @override
  String get uiStartNewSeason => 'Start ny sæson?';

  @override
  String get uiUpdateCurrent => 'Opdater nuværende';

  @override
  String get uiStartNewSeason2 => 'Start ny sæson';

  @override
  String get uiMissingResults => 'Mangler resultater';

  @override
  String get uiGoBack => 'Gå tilbage';

  @override
  String get uiStartAnyway => 'Start alligevel';

  @override
  String get uiSpring => 'Forår';

  @override
  String get uiSummer => 'Sommer';

  @override
  String get uiAutumn => 'Efterår';

  @override
  String get uiWinter => 'Vinter';

  @override
  String get uiNoTeamSelected => 'Ingen hold valgt.';

  @override
  String get uiTeamKeyFigures => 'Holdets nøgletal';

  @override
  String get uiTeamForm => 'Holdets form';

  @override
  String get uiForThisSeason => 'For denne sæson.';

  @override
  String get uiVotes => 'Stemmer';

  @override
  String get uiNoDataYet => 'Ingen data endnu.';

  @override
  String get uiSomeResultsAreLockedSeePlayer =>
      'Nogle resultater er låst. Se Player+ for at låse hele ranglisten op.';

  @override
  String get uiTheSeasonSInternalCompetitionStarts =>
      'Sæsonens interne konkurrence starter her.';

  @override
  String get uiSeasonDuels => 'Sæsondueller';

  @override
  String get uiBestPlayer => 'Bedste spiller';

  @override
  String get uiMostGoals => 'Flest mål';

  @override
  String get uiMostAssists => 'Flest assists';

  @override
  String get uiMostCards => 'Flest kort';

  @override
  String get uiCards => 'Kort';

  @override
  String get uiFineKing => 'Bødekongen';

  @override
  String get uiInternalTables => 'Interne ranglister';

  @override
  String get uiSeasonCompetitionsForOverallMvpGoals =>
      'Sæsonkonkurrencer for overall, MVP, mål, assists, kort og bøder på tværs af holdet.';

  @override
  String get uiLeagueComparison => 'Serie-sammenligning';

  @override
  String get uiComparePlayersWithOtherTeamsIn =>
      'Sammenlign spillere mod andre hold i samme række, når DBU data er synkroniseret.';

  @override
  String get uiHiddenPatterns => 'Skjulte mønstre';

  @override
  String get uiFormCurvesStreaksAndSmallInternal =>
      'Formkurver, streaks og små interne konkurrencer baseret på jeres egne kampdata.';

  @override
  String get uiTheTeamCompetitionBuiltAutomaticallyFrom =>
      'Holdkonkurrencen bygget automatisk ud fra jeres kampdata — mål, assists, streaks og bonusser.';

  @override
  String get uiCloseCalendar => 'Luk kalender';

  @override
  String get uiPreviousMonth => 'Forrige måned';

  @override
  String get uiNextMonth => 'Næste måned';

  @override
  String uiCalendarDay(Object a) {
    return 'Kalenderdag $a';
  }

  @override
  String get uiCouldNotFetchPointDetails => 'Kunne ikke hente pointdetaljer.';

  @override
  String get uiPointsStory => 'Pointfortælling';

  @override
  String get uiNoPointsInTheSelectedPeriod =>
      'Ingen point i den valgte periode.';

  @override
  String uiOnTheTeam(Object a) {
    return '#$a på holdet';
  }

  @override
  String get uiLeading => 'Fører';

  @override
  String get uiMovement => 'Bevægelse';

  @override
  String get uiTable => 'Rangliste';

  @override
  String get uiNoPointsYetRecordMatchData =>
      'Ingen point endnu. Registrer kampdata for at starte holdkonkurrencen.';

  @override
  String get uiRestOfTheTeam => 'Resten af holdet';

  @override
  String get uiTheTeamCompetition => 'Holdkonkurrencen';

  @override
  String get uiWhoIsNinForm => 'Hvem er i form?';

  @override
  String get uiMatchDataStreaksAndBonusesIn =>
      'Kampdata, streaks og bonusser samlet ét sted.';

  @override
  String get uiChoosePosition => 'Vælg position';

  @override
  String get uiAllPositions => 'Alle positioner';

  @override
  String get uiWhichPositionDoYouPlay => 'Hvilken position spiller du?';

  @override
  String get uiYourPositionGivesThePointRules =>
      'Din position giver pointreglerne den rigtige vægt.';

  @override
  String uiPoints(Object a) {
    return '$a point';
  }

  @override
  String get uiPleaseEnterYourEmail => 'Indtast venligst din email';

  @override
  String get uiName => 'Navn';

  @override
  String get uiPassword => 'Adgangskode';

  @override
  String get uiCreateAccount => 'Opret konto';

  @override
  String get uiHomeTeam => 'Hjemmehold';

  @override
  String get uiEGSNderjyske => 'Fx Sønderjyske';

  @override
  String get uiAwayTeam => 'Udehold';

  @override
  String get uiEGAgf => 'Fx AGF';

  @override
  String get uiEGSydbankPark => 'Fx Sydbank Park';

  @override
  String get uiOptionalComments => 'Evt. kommentarer';

  @override
  String get uiFillInBothTeamsAndThe =>
      'Udfyld begge hold, lokation og vælg dato.';

  @override
  String get uiTheFirstAndSecondTeamCannot =>
      'Første og andet hold må ikke være ens.';

  @override
  String get uiNoStandingsAvailable => 'Ingen stilling tilgængelig';

  @override
  String uiTeams(Object a) {
    return '$a hold';
  }

  @override
  String get uiLeague => 'Serie';

  @override
  String uiLeague2(Object a) {
    return 'Serie $a';
  }

  @override
  String get uiTheSeasonSInternalLeague => 'Sæsonens interne liga';

  @override
  String get uiYourOverallRanking => 'Din overall placering';

  @override
  String get uiMvpCardsAndFines => 'MVP, kort og bøder';

  @override
  String get uiTheSeasonDuel => 'Sæsonduellen';

  @override
  String get ui84Points => '84 point';

  @override
  String get ui79Points => '79 point';

  @override
  String get uiYou => 'Dig?';

  @override
  String get uiPoints3 => '? point';

  @override
  String get uiSeeTheCompetitions => 'Se konkurrencerne';

  @override
  String get uiOverallPlayerOfTheMatchGoals =>
      'Overall, kampens spiller, mål, assists, kort og bøder i én intern sæsonkamp.';

  @override
  String get uiEG100 => 'F.eks. 100';

  @override
  String get uiRegistrationFailed => 'Registrering mislykkedes';

  @override
  String get uiPleaseEnterYourPassword => 'Indtast venligst din adgangskode';

  @override
  String get uiLoginFailed => 'Login mislykkedes';

  @override
  String get uiLogIn => 'Log ind';

  @override
  String get uiNoMatchesFound => 'Ingen kampe fundet.';

  @override
  String get uiGoalkeeper => 'Målmand';

  @override
  String get uiDefence => 'Forsvar';

  @override
  String get uiMidfield => 'Midtbane';

  @override
  String get uiAttack => 'Angreb';

  @override
  String get squadNoPosition => 'Ingen position';

  @override
  String get uiMatchEvents => 'Kampbegivenheder';

  @override
  String get ui3Months => '3 måneder';

  @override
  String get uiSeason2 => 'Sæson';

  @override
  String get uiAll => 'Alle';

  @override
  String get uiCentreBack => 'Stopper';

  @override
  String get uiBackWingback => 'Back / wingback';

  @override
  String get uiDefensiveMidfield => 'Defensiv midtbane';

  @override
  String get uiAttackingMidfield => 'Offensiv midtbane';

  @override
  String get uiWinger => 'Wing';

  @override
  String get uiStriker => 'Angriber';

  @override
  String get uiStillToBePaid => 'Mangler at blive betalt';

  @override
  String get uiAmountToDeposit => 'Beløb til indbetaling';

  @override
  String get uiPleaseEnterAnAmountGreaterThan =>
      'Indtast venligst et beløb større end 0 kr.';

  @override
  String get uiCouldNotFetchTheDbuImport =>
      'Kunne ikke hente DBU-importlogik fra serveren.';

  @override
  String get uiDbuLogin => 'DBU Login';

  @override
  String get uiSyncStandings => 'Synkroniser stilling';

  @override
  String get uiLoading => 'Indlæser';

  @override
  String get uiCouldNotProcessTheRequest2 => 'Kunne ikke behandle anmodning.';

  @override
  String get uiTeamRequests => 'Holdanmodninger';

  @override
  String uiAwaitingApproval(Object a) {
    return 'Afventer godkendelse ($a)';
  }

  @override
  String get uiNewRequest => 'Ny anmodning';

  @override
  String uiRequested(Object a, Object b) {
    return 'Anmodet $a/$b';
  }

  @override
  String get uiAddNoteOptional => 'Tilføj note (valgfri)';

  @override
  String get uiCouldNotFetchPolls => 'Kunne ikke hente afstemninger.';

  @override
  String get uiWon => 'Vundne';

  @override
  String get uiDrawn => 'Uafgjorte';

  @override
  String get uiLost => 'Tabte';

  @override
  String get uiCouldNotCreateThePoll => 'Kunne ikke oprette afstemningen.';

  @override
  String get uiCastAtLeastOneVoteTo =>
      'Afgiv mindst én stemme for at gemme afstemningen.';

  @override
  String get uiCouldNotSaveThePoll => 'Kunne ikke gemme afstemningen.';

  @override
  String get uiThereAreNoMatchesToCreate =>
      'Der er ingen kampe at oprette en afstemning for.';

  @override
  String get uiChooseAValidMatch => 'Vælg en gyldig kamp.';

  @override
  String get uiAPollAlreadyExistsForThe =>
      'Afstemning til kampen eksisterer allerede. Vælg en anden kamp.';

  @override
  String get uiCastAtLeastOneVoteTo2 =>
      'Afgiv mindst én stemme for at oprette en afstemning.';

  @override
  String get uiKopaCouldNotStart => 'Kopa kunne ikke starte.';

  @override
  String uiOpenMatch(Object a) {
    return 'Åbn kamp: $a';
  }

  @override
  String get uiBringYourTeamNtogether => 'Saml dit hold\nét sted';

  @override
  String get uiMyStats => 'Mine Stats';

  @override
  String get uiCardsYR => 'Kort (G/R)';

  @override
  String get uiShowFullTable => 'VIS FULD TABEL';

  @override
  String get uiNoRanking => 'Ingen placering';

  @override
  String get uiSomethingWentWrongDuringLoginTry =>
      'Der skete en fejl under login. Prøv igen.';

  @override
  String get uiSomethingWentWrongDuringRegistrationTry =>
      'Der skete en fejl under registering. Prøv igen.';

  @override
  String get uiCouldNotFetchSeasons => 'Kunne ikke hente sæsoner';

  @override
  String get uiCouldNotStartANewSeason => 'Kunne ikke starte ny sæson';

  @override
  String get uiUpdateRequired => 'Opdatering påkrævet';

  @override
  String get uiANewVersionOfKopaIs =>
      'En ny version af Kopa er tilgængelig. Opdater venligst for at fortsætte din holdoplevelse.';

  @override
  String get uiUpdateNow => 'Opdater nu';

  @override
  String get uiMatchSchedule => 'Kampprogram';

  @override
  String get uiNoDataAvailable => 'Ingen data tilgængelig';

  @override
  String get uiWin => 'Sejr';

  @override
  String get uiDraw => 'Uafgjort';

  @override
  String get uiLoss => 'Tabt';

  @override
  String get uiLoginFailedPleaseCheckYourCredentials =>
      'Forkert e-mail eller adgangskode';

  @override
  String get uiRegistrationFailedPleaseTryAgain =>
      'Registrering mislykkedes. Prøv igen.';

  @override
  String get uiOutstandingFines => 'Udestående Bøder';

  @override
  String get uiTrainingAttendance => 'Træningsfremmøde';

  @override
  String get uiNotSelectedYet => 'Ikke valgt endnu';

  @override
  String uiVotes3(Object a) {
    return 'Stemmer: $a';
  }

  @override
  String get uiCouldNotFetchTheMatchSchedule =>
      'Kunne ikke hente kampprogrammet.';

  @override
  String get uiFormLast5 => 'Form (Seneste 5)';

  @override
  String get uiNotAssigned => 'Ikke tildelt';

  @override
  String get uiCouldNotFetchInForm => 'Kunne ikke hente In-form.';

  @override
  String uiTeamBadge(Object a) {
    return '$a holdmærke';
  }

  @override
  String uiTeamLeaderNames(Object a) {
    return 'Holdleder: $a';
  }

  @override
  String get uiLandingIntro =>
      'Kampe, holdopstilling og bødekasse. Din plads er klar.';

  @override
  String get uiNewSeasonBody =>
      'Der er allerede en aktiv sæson. Du kan opdatere det nuværende kampprogram, eller starte en ny sæson før den nye DBU-plan importeres. Hvis der mangler resultater fra den aktive sæson, advarer Kopa dig før sæsonen startes.';

  @override
  String uiMissingResultsBody(Object a, Object b) {
    return 'Der mangler resultater på $a $b i den aktive sæson. Du kan stadig starte en ny sæson, men de gamle kampe vil være låst til den afsluttede sæson uden fulde resultater.';
  }

  @override
  String uiOneEvent(Object a) {
    return '$a hændelse';
  }

  @override
  String uiManyEvents(Object a) {
    return '$a hændelser';
  }

  @override
  String get uiMatchSingular => 'kamp';

  @override
  String get uiMatchPlural => 'kampe';

  @override
  String get uiWeekdayInitials => 'M,T,O,T,F,L,S';

  @override
  String get uiPositionLeftBack => 'Venstre back';

  @override
  String get uiPositionCentreBack => 'Centerback';

  @override
  String get uiPositionRightBack => 'Højre back';

  @override
  String get uiPositionLeftMidfield => 'Venstre midtbane';

  @override
  String get uiPositionCentralMidfield => 'Central midtbane';

  @override
  String get uiPositionRightMidfield => 'Højre midtbane';

  @override
  String get uiPositionLeftWing => 'Venstre wing';

  @override
  String get uiPositionRightWing => 'Højre wing';

  @override
  String get uiPositionShortGoalkeeper => 'MV';

  @override
  String get uiPositionShortLeftBack => 'VB';

  @override
  String get uiPositionShortRightBack => 'HB';

  @override
  String get uiPositionShortLeftMidfield => 'VM';

  @override
  String get uiPositionShortRightMidfield => 'HM';

  @override
  String get uiPositionShortLeftWing => 'VW';

  @override
  String get uiPositionShortRightWing => 'HW';

  @override
  String get uiPositionShortDefender => 'F';

  @override
  String get uiPositionShortForward => 'A';

  @override
  String get uiPointsLabel => 'point';

  @override
  String get uiPlayerPlusIntro =>
      'Hvem bliver holdets bedste spiller, hvem tager flest kampens spiller, og hvem ender øverst i de sjove lister? Brug siden som overblik over Player+ universet.';

  @override
  String uiStartupFailedWithError(Object a) {
    return 'Kopa kunne ikke starte.\n$a';
  }

  @override
  String get uiFindingNextSeason => 'Finder holdets næste sæson på DBU…';

  @override
  String get uiNextSeasonFoundTitle => 'Næste sæson fundet';

  @override
  String get uiNextSeasonFoundBody =>
      'Vi har fundet holdets næste turnering på DBU ud fra den sæson, I lige har spillet. Vælg den for at starte den nye sæson og importere kampprogrammet.';

  @override
  String uiNextSeasonMatches(int count, String date) {
    return '$count kampe · første kamp $date';
  }

  @override
  String get uiFindOnDbuMyself => 'Find den selv på DBU';

  @override
  String get matchSeasonPickerTitle => 'Vælg sæson';

  @override
  String get matchSeasonActive => 'Aktiv';

  @override
  String get matchSeasonPreviousSeasons => 'Tidligere sæsoner';

  @override
  String get matchSeasonFinished => 'Afsluttet sæson';

  @override
  String matchSeasonViewingRange(String range) {
    return 'Du ser kampe fra $range';
  }

  @override
  String get matchSeasonBackToCurrent => 'Til nuværende';

  @override
  String matchSeasonStartedOn(String date) {
    return 'Startet $date';
  }

  @override
  String matchSeasonSelectorLabel(String name) {
    return 'Sæson $name. Skift sæson';
  }

  @override
  String get matchSeasonClose => 'Luk';

  @override
  String get matchSeasonNoMatches => 'Ingen kampe i denne sæson.';

  @override
  String get matchSeasonSummaryMatches => 'Kampe';

  @override
  String get matchSeasonSummaryWon => 'Vundet';

  @override
  String get matchSeasonSummaryDrawn => 'Uafgjort';

  @override
  String get matchSeasonSummaryLost => 'Tabt';

  @override
  String get resultLetterWin => 'V';

  @override
  String get resultLetterDraw => 'U';

  @override
  String get resultLetterLoss => 'T';

  @override
  String get statisticsAssists => 'Assists';

  @override
  String get statisticsFormTitle => 'Form';

  @override
  String get statisticsNoFormYet => 'Ingen spillede kampe endnu.';

  @override
  String get inFormCategoryOffensive => 'Offensiv';

  @override
  String get inFormCategoryDefensive => 'Defensiv';

  @override
  String get inFormCategoryTeamResult => 'Holdresultat';

  @override
  String get inFormCategoryDiscipline => 'Disciplin';

  @override
  String get inFormCategoryParticipation => 'Deltagelse og hæder';

  @override
  String get inFormCategoryBonus => 'Streaks og bonusser';

  @override
  String get inFormCategoryOffensiveDescription =>
      'Mål, assists og andre offensive aktioner.';

  @override
  String get inFormCategoryDefensiveDescription =>
      'Clean sheets, mål imod og reddede straffespark.';

  @override
  String get inFormCategoryTeamResultDescription =>
      'Point for holdets samlede præstation.';

  @override
  String get inFormCategoryDisciplineDescription =>
      'Kort og andre disciplinære hændelser.';

  @override
  String get inFormCategoryParticipationDescription =>
      'Spillede kampe, stemmer og kåringer som kampens spiller.';

  @override
  String get inFormCategoryBonusDescription =>
      'Ekstra point for streaks, formperioder og måneds- eller sæsonpriser.';

  @override
  String get inFormColumnPlayer => 'Spiller';

  @override
  String get inFormLegendLatest => 'seneste';

  @override
  String get inFormLegendToFirst => 'til nr. 1';

  @override
  String get inFormPointsSystem => 'Pointsystem';

  @override
  String get inFormPointsSystemIntro =>
      'Dine point afhænger af den position, du spillede.';

  @override
  String get inFormPointsSystemExtras =>
      'Oveni kommer streaks og formbonusser samt måneds- og sæsonpriser.';

  @override
  String get inFormMatches => 'Kampe';

  @override
  String get inFormHome => 'Hjemme';

  @override
  String get inFormAway => 'Ude';

  @override
  String get inFormUnknownOpponent => 'Ukendt modstander';

  @override
  String inFormPlayedAs(String position) {
    return 'Spillede som $position';
  }

  @override
  String get inFormPositionChanged => 'ændret for denne kamp';

  @override
  String get inFormEditMatch => 'Ret kampdata';

  @override
  String get inFormChangePosition => 'Skift position';

  @override
  String get inFormMatchPosition => 'Position i kampen';

  @override
  String get inFormMatchPositionHint =>
      'Spillede du en anden position end normalt? Vælg den her, så dine point passer.';

  @override
  String get inFormUseProfilePosition => 'Normal position';

  @override
  String get inFormMatchDataPoints => 'Datapunkter';

  @override
  String get inFormMatchDataPointsHint =>
      'Det, som kampforløbet ikke kan vise. Afgørende mål beregnes automatisk, så ret det kun, hvis det er forkert.';

  @override
  String get inFormOwnGoals => 'Selvmål';

  @override
  String get inFormPenaltiesMissed => 'Brændte straffespark';

  @override
  String get inFormPenaltiesSaved => 'Reddede straffespark';

  @override
  String get inFormDecisiveGoals => 'Afgørende mål';

  @override
  String get inFormSave => 'Gem';

  @override
  String get inFormSaveFailed => 'Kunne ikke gemme. Prøv igen.';

  @override
  String get inFormSaved => 'Gemt – pointene er opdateret';

  @override
  String get inFormSeeHowPointsWork => 'Sådan får du point';

  @override
  String get inFormPointsSystemLoadFailed => 'Kunne ikke hente pointsystemet.';

  @override
  String get seasonOverEyebrow => 'Sæsonen er slut';

  @override
  String get seasonOverTitle => 'Tak for kampen!';

  @override
  String get seasonEmptyEyebrow => 'Ingen kampe endnu';

  @override
  String get seasonEmptyTitle => 'Klar til kickoff';

  @override
  String get seasonRecapTitle => 'Sæsonen i tal';

  @override
  String get seasonRecapMatches => 'Kampe';

  @override
  String get seasonRecapRecord => 'V-U-T';

  @override
  String get seasonRecapGoals => 'Mål';

  @override
  String get seasonChecking => 'Kigger efter næste sæson på DBU…';

  @override
  String get seasonWaitingTitle => 'Venter på næste sæson';

  @override
  String get seasonWaitingBody =>
      'DBU har endnu ikke offentliggjort jeres næste turnering. Vi tjekker hver dag og giver besked, så snart den er klar.';

  @override
  String seasonLastChecked(String time) {
    return 'Sidst tjekket $time';
  }

  @override
  String get seasonCheckAgain => 'Tjek igen';

  @override
  String get seasonImportAnyway => 'Jeg ved, den er der – importér alligevel';

  @override
  String get seasonReadyBadge => 'Ny sæson klar';

  @override
  String get seasonReadyTitle => 'Jeres næste sæson er på DBU';

  @override
  String seasonReadyMatches(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kampe · første $date',
      one: '1 kamp · første $date',
      zero: 'Første kamp $date',
    );
    return '$_temp0';
  }

  @override
  String get seasonStartNew => 'Start ny sæson';

  @override
  String get seasonNotThisOne => 'Ikke den rigtige? Find den på DBU';

  @override
  String get seasonManualTitle => 'Klar til en ny sæson?';

  @override
  String get seasonManualBody =>
      'Importér kampprogrammet fra DBU for at starte næste sæson.';

  @override
  String get wrappedMissingResultEyebrow => 'Sæsonen er næsten slut';

  @override
  String get wrappedMissingResultTitle => 'Der mangler et resultat';

  @override
  String get wrappedMissingResultBody =>
      'Indtast resultatet af sidste kamp, så kan vi pakke jeres sæson ind.';

  @override
  String wrappedMissingResultMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kampe mere mangler resultat',
      one: '1 kamp mere mangler resultat',
    );
    return '$_temp0';
  }

  @override
  String get wrappedEnterResult => 'Indtast resultat';

  @override
  String get wrappedMissingResultPlayerHint =>
      'Holdlederen indtaster resultatet, så er jeres Season Wrapped klar.';

  @override
  String get wrappedTeaserEyebrow => 'Season Wrapped';

  @override
  String get wrappedTeaserTitle => 'Jeres sæson er pakket ind';

  @override
  String get wrappedTeaserBody =>
      'Målkongen, kampens spiller og din egen sæson.';

  @override
  String get wrappedTeaserCta => 'Se jeres Wrapped';

  @override
  String get wrappedSkip => 'Spring over – gå til næste sæson';

  @override
  String get wrappedWatchAgain => 'Se jeres Season Wrapped igen';

  @override
  String wrappedProgress(int current, int total) {
    return 'Season Wrapped · $current/$total';
  }

  @override
  String get wrappedClose => 'Luk';

  @override
  String get wrappedCustomize => 'Tilpas Wrapped';

  @override
  String get wrappedPrevious => 'Forrige slide';

  @override
  String get wrappedNext => 'Næste slide';

  @override
  String get wrappedIntroTitle => 'Sæsonen,\npakket\nind.';

  @override
  String wrappedIntroBody(int matches, int goals) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: '$matches kampe',
      one: '1 kamp',
    );
    return '$_temp0. $goals mål. Et hold. Lad os se tilbage.';
  }

  @override
  String get wrappedTapToContinue => 'Tryk for at fortsætte →';

  @override
  String get wrappedTeamEyebrow => 'Holdet i tal';

  @override
  String wrappedTeamWinsLabel(int played) {
    return 'sejre\ni $played kampe';
  }

  @override
  String wrappedTeamDrawsLosses(int draws, int losses) {
    return '$draws uafgjorte · $losses nederlag';
  }

  @override
  String get wrappedGoalsFor => 'mål scoret';

  @override
  String get wrappedGoalsAgainst => 'mål imod';

  @override
  String get wrappedLastFive => 'Sidste kampe';

  @override
  String get wrappedFormWin => 'V';

  @override
  String get wrappedFormDraw => 'U';

  @override
  String get wrappedFormLoss => 'T';

  @override
  String wrappedBestStreak(int count) {
    return 'Bedste stime: $count sejre i træk.';
  }

  @override
  String wrappedYouEyebrow(String name) {
    return 'Din sæson, $name';
  }

  @override
  String get wrappedMatchesPlayed => 'kampe spillet';

  @override
  String get wrappedGoals => 'mål';

  @override
  String get wrappedAssists => 'assists';

  @override
  String get wrappedTraining => 'træning';

  @override
  String get wrappedYouTopAttendance => 'Ingen var med i flere kampe end dig.';

  @override
  String wrappedYouMoreMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kun $count spillere var med i flere kampe end dig.',
      one: 'Kun én spiller var med i flere kampe end dig.',
    );
    return '$_temp0';
  }

  @override
  String get wrappedFormEyebrow => 'Kopa-form';

  @override
  String get wrappedFormYouFinished => 'Du sluttede som';

  @override
  String wrappedFormOfPlayers(int count) {
    return 'af $count\nspillere';
  }

  @override
  String wrappedFormWinner(String name) {
    return '$name vandt Kopa-form';
  }

  @override
  String get wrappedYouSuffix => '(dig)';

  @override
  String get wrappedGoalsEyebrow => 'Målkongen';

  @override
  String wrappedGoalsLine(int goals, int percent) {
    return '$goals mål · $percent% af holdets mål';
  }

  @override
  String get wrappedAssistsEyebrow => 'Assistkongen';

  @override
  String wrappedAssistsLine(int count) {
    return '$count oplæg til holdkammeraterne';
  }

  @override
  String get wrappedDuoTitle => 'Sæsonens makkerpar';

  @override
  String wrappedDuoGoals(int count) {
    return '$count mål sammen';
  }

  @override
  String get wrappedMotmEyebrow => 'Kampens spiller';

  @override
  String wrappedMotmLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'kåret $count gange af holdet',
      one: 'kåret 1 gang af holdet',
    );
    return '$_temp0';
  }

  @override
  String wrappedSeasonMatches(int count) {
    return 'Sæsonens $count kampe';
  }

  @override
  String get wrappedIronEyebrow => 'Jernmanden';

  @override
  String get wrappedIronAll => 'Med i hver eneste kamp.';

  @override
  String get wrappedIronMost => 'Med i flest kampe.';

  @override
  String get wrappedFinesEyebrow => 'Bødekongen';

  @override
  String get wrappedFinesLine => 'i bødekassen denne sæson';

  @override
  String wrappedFinesTotal(String amount) {
    return 'Holdet samlede $amount ind i alt.';
  }

  @override
  String get wrappedCardsEyebrow => 'Kortkongen';

  @override
  String wrappedCardsLine(int yellow, int red) {
    String _temp0 = intl.Intl.pluralLogic(
      yellow,
      locale: localeName,
      other: '$yellow gule',
      one: '1 gult',
    );
    String _temp1 = intl.Intl.pluralLogic(
      red,
      locale: localeName,
      other: '$red røde',
      one: '1 rødt',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get wrappedCardsFooter => 'Dommerens bedste ven.';

  @override
  String get wrappedLanternEyebrow => 'Den røde lanterne';

  @override
  String wrappedLanternLine(int rank, int count) {
    return 'nr. $rank af $count i Kopa-form';
  }

  @override
  String get wrappedLanternFooter =>
      'Nogen skal holde lanternen tændt. Næste sæson er en ny chance.';

  @override
  String get wrappedOutroTitle => 'Sæsonens priser';

  @override
  String get wrappedOutroYou => 'Din sæson';

  @override
  String wrappedOutroYouLine(int goals, int assists) {
    return '$goals mål · $assists assists';
  }

  @override
  String get wrappedShare => 'Del jeres Wrapped';

  @override
  String get wrappedShareText => 'Vores sæson i Kopa';

  @override
  String get wrappedContinue => 'Videre til næste sæson';

  @override
  String get wrappedSettingsTitle => 'Hvad skal med i Wrapped?';

  @override
  String get wrappedSettingsBody =>
      'Vi har fundet de kategorier, holdet har data til. Slå dem fra, I ikke vil have med.';

  @override
  String get wrappedSettingsSave => 'Gem';

  @override
  String get wrappedSettingsError => 'Kunne ikke gemme. Prøv igen.';

  @override
  String get wrappedSettingsNoData => 'Ikke nok data i denne sæson';

  @override
  String wrappedDetailForm(int count) {
    return '$count spillere med Kopa-form-point';
  }

  @override
  String wrappedDetailGoals(int count) {
    return '$count mål registreret';
  }

  @override
  String wrappedDetailAssists(int count) {
    return '$count assists registreret';
  }

  @override
  String wrappedDetailMotm(int count) {
    return 'Der er stemt i $count kampe';
  }

  @override
  String wrappedDetailIron(int count) {
    return 'Flest kampe: $count';
  }

  @override
  String wrappedDetailFines(String amount) {
    return '$amount i bøder';
  }

  @override
  String wrappedDetailCards(int count) {
    return '$count kort registreret';
  }

  @override
  String get wrappedDetailLantern => 'Sjov pris · sidst i Kopa-form';

  @override
  String get fineBoxMarkPaid => 'Markér som betalt';

  @override
  String fineBoxMarkPaidBody(String fine, String name) {
    return 'Markér $fine for $name som betalt? Beløbet lægges i bødekassen.';
  }

  @override
  String fineBoxMarkAllPaid(String amount) {
    return 'Markér alle som betalt ($amount)';
  }

  @override
  String fineBoxMarkAllPaidBody(String name, String amount) {
    return 'Markér alle ${name}s ubetalte bøder ($amount) som betalt? Beløbet lægges i bødekassen.';
  }

  @override
  String get fineBoxMarkPaidFailed =>
      'Bøden kunne ikke markeres som betalt. Prøv igen.';

  @override
  String get fineDetailPlayer => 'Spiller';

  @override
  String get fineDetailAmount => 'Beløb';

  @override
  String get fineDetailStatus => 'Status';

  @override
  String get fineDetailUnpaid => 'Ikke betalt';

  @override
  String get fineDetailGiven => 'Givet';

  @override
  String get fineDetailMatch => 'Kamp';

  @override
  String get fineDetailNote => 'Note';

  @override
  String get fineDetailClose => 'Luk';

  @override
  String get fineAssignNoMatch => 'Ingen kamp';

  @override
  String get fineAssignPickMatch => 'Hvilken kamp blev bøden givet i?';

  @override
  String fineMatchAgainst(String opponent) {
    return 'mod $opponent';
  }

  @override
  String get homeNextTraining => 'Næste træning';

  @override
  String get wrappedAssistsLeaders => 'Flest oplæg';

  @override
  String get settingsSectionMatches => 'Kampe';

  @override
  String get settingsSectionSeason => 'Sæson & DBU';

  @override
  String get settingsSectionTeam => 'Hold';

  @override
  String get settingsSectionMe => 'Mig';

  @override
  String get settingsSectionFeatures => 'Funktioner';

  @override
  String get settingsFeatureStatisticsTitle => 'Statistik';

  @override
  String get settingsFeatureStatisticsSubtitle =>
      'Mål, assists og ranglister for holdet';

  @override
  String get settingsFeatureFineBoxTitle => 'Bødekasse';

  @override
  String get settingsFeatureFineBoxSubtitle =>
      'Bøder, indbetalinger og holdets kasse';

  @override
  String get settingsFeaturesHint =>
      'Slår du en funktion fra, forsvinder den for hele holdet. Intet bliver slettet, og du kan slå den til igen.';

  @override
  String get settingsPlaysMatchesTitle => 'Jeg spiller kampe';

  @override
  String get settingsPlaysMatchesSubtitle =>
      'Slå fra, hvis du ikke selv spiller. Så kan du ikke udtages.';

  @override
  String get settingsInvitePlayers => 'Inviter spillere';

  @override
  String settingsPendingBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spillere venter',
      one: '1 spiller venter',
    );
    return '$_temp0';
  }

  @override
  String get settingsPendingBannerBody =>
      'Godkend dem, så de kan melde sig til kampe.';

  @override
  String get settingsJoinRequestsNone => 'Ingen venter lige nu';

  @override
  String settingsJoinRequestsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count venter på godkendelse',
      one: '1 venter på godkendelse',
    );
    return '$_temp0';
  }

  @override
  String get settingsTeamLogoTitle => 'Holdlogo';

  @override
  String get settingsTeamLogoSubtitle => 'Form, farve og initialer';

  @override
  String get settingsMatchDayTitle => 'Tilmelding & kampdag';

  @override
  String get settingsMatchDayIntro => 'Sådan fungerer kampene for hele holdet.';

  @override
  String get settingsSignupQuestion => 'Hvem kommer med til kampen?';

  @override
  String get settingsRsvpFirstComeDescription =>
      'Spillere der melder sig til, kommer automatisk med.';

  @override
  String get settingsRsvpLeaderDescription =>
      'Spillerne melder sig klar, og holdlederen udvælger truppen blandt dem.';

  @override
  String get teamRsvpSquadOption => 'Træneren udtager';

  @override
  String get settingsRsvpSquadDescription =>
      'Hele truppen er til rådighed. Træneren udtager holdet, og spillerne melder kun afbud, hvis de ikke kan.';

  @override
  String get matchSquadAvailableTitle => 'Du er til rådighed';

  @override
  String get matchSquadSelectedStatus => 'Udtaget';

  @override
  String get matchSquadAvailableStatus => 'Til rådighed';

  @override
  String get matchSquadWithdraw => 'Meld afbud';

  @override
  String get settingsMeetingTimeSection => 'Mødetid';

  @override
  String get settingsMeetingTimeLabel => 'Mød op før kampstart';

  @override
  String get settingsMeetingNone => 'Ingen';

  @override
  String settingsMeetingMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String settingsMeetingPreview(String kickoff, String meeting) {
    return 'Kampstart kl. $kickoff → mødetid kl. $meeting';
  }

  @override
  String get settingsMeetingPreviewNone =>
      'Ingen standard. Du sætter mødetiden på hver kamp.';

  @override
  String settingsMeetingSummary(int minutes) {
    return 'Mødetid $minutes min før';
  }

  @override
  String get settingsTasksSection => 'Opgaver på kampdagen';

  @override
  String get settingsTasksSubtitle => 'Faste opgaver der går på omgang';

  @override
  String get settingsAutosaveHint => 'Ændringer gemmes automatisk';

  @override
  String get settingsSaving => 'Gemmer...';

  @override
  String get settingsSaved => 'Gemt';

  @override
  String get settingsSaveFailed => 'Kunne ikke gemme. Prøv igen.';

  @override
  String get settingsSeasonSubtitle => 'Kampprogram og stilling fra DBU';

  @override
  String get settingsSeasonIntro =>
      'Hent holdets kampe og puljens stilling fra DBU.';

  @override
  String get settingsSeasonScheduleTitle => 'Kampprogram';

  @override
  String get settingsSeasonScheduleBody =>
      'Importér kampe eller start en ny sæson.';

  @override
  String get settingsSeasonImportAction => 'Importér';

  @override
  String get settingsSeasonStandingsTitle => 'Stilling';

  @override
  String get settingsSeasonStandingsBody =>
      'Opdatér stillingen og holdene i puljen.';

  @override
  String get settingsSeasonSyncAction => 'Synkronisér';

  @override
  String get settingsSeasonDbuHint =>
      'Du logger ind via DBU Kampklar, og Kopa henter dit holds data.';

  @override
  String get settingsSignupLimitSection => 'Pladser';

  @override
  String get settingsSignupLimitToggle => 'Begræns antal tilmeldte';

  @override
  String get settingsSignupLimitLabel => 'Pladser pr. kamp';

  @override
  String settingsSignupLimitHelpOn(int count) {
    return 'Når $count har meldt sig til, kommer resten på venteliste og rykker automatisk op, hvis nogen melder fra.';
  }

  @override
  String get settingsSignupLimitHelpOff =>
      'Alle der melder sig til, kommer med.';

  @override
  String get settingsSignupLimitDecrease => 'Færre pladser';

  @override
  String get settingsSignupLimitIncrease => 'Flere pladser';

  @override
  String settingsSignupLimitSummary(int count) {
    return 'maks $count';
  }

  @override
  String get settingsSeasonCurrentLabel => 'Aktuel sæson';

  @override
  String get settingsSeasonNone => 'Ingen aktiv sæson';

  @override
  String settingsSeasonPoolTeams(int count) {
    return '$count hold';
  }

  @override
  String get settingsSeasonStatMatches => 'kampe';

  @override
  String get settingsSeasonStatPlayed => 'spillet';

  @override
  String get settingsSeasonStatPosition => 'plads';

  @override
  String settingsSeasonPositionValue(int position) {
    return '$position.';
  }

  @override
  String get settingsSeasonFetchSection => 'Hent fra DBU';

  @override
  String settingsSeasonScheduleMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kampe i sæsonen',
      one: '1 kamp i sæsonen',
    );
    return '$_temp0';
  }

  @override
  String get settingsSeasonScheduleEmpty => 'Ikke importeret endnu';

  @override
  String settingsSeasonStandingsUpdated(String date) {
    return 'Opdateret $date';
  }

  @override
  String get settingsSeasonStandingsNever => 'Ikke hentet endnu';

  @override
  String get settingsSeasonChangeSection => 'Sæsonskifte';

  @override
  String get settingsSeasonNextTitle => 'Start næste sæson';

  @override
  String settingsSeasonNextReady(String label, int count) {
    return '$label er klar på DBU med $count kampe.';
  }

  @override
  String get settingsSeasonNextWaiting =>
      'DBU har ikke offentliggjort næste sæson endnu. Du kan stadig starte den manuelt.';

  @override
  String get settingsSeasonNextUnknown =>
      'Importér den nye sæsons kampprogram, når DBU har offentliggjort det.';

  @override
  String get settingsSeasonNextButton => 'Start ny sæson';

  @override
  String settingsSeasonNextReadyButton(String label) {
    return 'Start $label';
  }

  @override
  String get settingsSeasonOtherSources => 'Andre kilder';

  @override
  String get settingsSeasonCreateMatch => 'Opret kamp manuelt';

  @override
  String get settingsSeasonCreateMatchSubtitle => 'Træningskampe og pokalkampe';

  @override
  String homeProfilePendingRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spillere venter på godkendelse',
      one: '1 spiller venter på godkendelse',
    );
    return 'Profil, $_temp0';
  }

  @override
  String get appExitConfirmTitle => 'Luk Kopa?';

  @override
  String get appExitConfirmMessage => 'Vil du lukke appen?';

  @override
  String get appExitConfirmExit => 'Luk appen';

  @override
  String get appExitConfirmStay => 'Bliv';

  @override
  String get settingsSectionPrivacy => 'Privatliv';

  @override
  String get settingsAnalyticsTitle => 'Del brugsdata';

  @override
  String get settingsAnalyticsSubtitle =>
      'Hjælper os med at forbedre Kopa. Dit navn og din e-mail deles aldrig';

  @override
  String get matchEventOpponentGoal => 'Modstandermål';

  @override
  String matchEventOpponentGoalFor(String team) {
    return 'Mål til $team';
  }

  @override
  String get matchEventOpponentGoalHint =>
      'Målet vises i kampforløbet uden spiller.';

  @override
  String get matchEventAddTitle => 'Tilføj hændelse';

  @override
  String get matchEventSaved => 'Hændelsen er gemt';

  @override
  String get matchEventPlayersInMatch => 'Med i kampen';

  @override
  String get matchEventPlayersRest => 'Resten af truppen';

  @override
  String get matchEventMinuteLabel => 'Minut (valgfrit)';

  @override
  String get matchEventSaveAndAddAnother => 'Gem og tilføj ny';

  @override
  String get matchEventSave => 'Gem';

  @override
  String get matchEventChoosePlayer => 'Vælg spiller';

  @override
  String matchEventClearPlayer(String name) {
    return 'Fjern $name';
  }

  @override
  String get externalPlayerTag => 'Lånespiller';

  @override
  String get externalPlayerSavedTitle => 'Tidligere lånespillere';

  @override
  String get externalPlayerNewTitle => 'Ny lånespiller';

  @override
  String get externalPlayerPhoneLabel => 'Mobilnummer (valgfrit)';

  @override
  String get externalPlayerPhoneInvalid =>
      'Tjek nummeret. Brug kun tal og eventuelt + først.';

  @override
  String get externalPlayerPhoneHint =>
      'Med et mobilnummer kan du sende en sms om kampen. Spilleren gemmes, så du nemt kan tilføje dem igen.';

  @override
  String get externalPlayerAlreadyAdded => 'Er med i kampen';

  @override
  String get externalPlayerRemoveSaved => 'Fjern fra listen';

  @override
  String externalPlayerRemoveSavedConfirm(String name) {
    return 'Fjern $name fra listen over lånespillere? Kampe, de har spillet, ændres ikke.';
  }

  @override
  String get externalPlayerSendSms => 'Skriv sms';

  @override
  String externalPlayerSmsPromptTitle(String name) {
    return 'Send sms til $name?';
  }

  @override
  String get externalPlayerSmsPromptBody =>
      'Vi åbner din sms-app med en besked om kampen. Du sender den selv.';

  @override
  String get externalPlayerSmsSkip => 'Ikke nu';

  @override
  String get externalPlayerSmsSend => 'Skriv sms';

  @override
  String externalPlayerSmsBody(
      String name, String match, String date, String time, String location) {
    return 'Hej $name! Du er med som lånespiller til $match $date kl. $time. Sted: $location.';
  }

  @override
  String get externalPlayerSmsMatch => 'kampen';

  @override
  String externalPlayerSmsMatchAgainst(String opponent) {
    return 'kampen mod $opponent';
  }

  @override
  String externalPlayerSmsMeeting(String time) {
    return 'Vi mødes kl. $time.';
  }

  @override
  String externalPlayerSmsSignature(String team) {
    return 'Hilsen $team';
  }

  @override
  String get externalPlayerSmsFailed => 'Sms-appen kunne ikke åbnes.';

  @override
  String get matchTasksHandOverHint =>
      'Tryk på en spiller for at give opgaven videre. Køen rykker af sig selv, når kampen er spillet. Tog en anden opgaven, så vælg dem her: de rykker bagerst, og den, der skulle have haft den, står forrest næste gang.';

  @override
  String get matchRsvpYouAreSelected => 'Du er udtaget';

  @override
  String get matchRsvpAvailabilityQuestion => 'Kan du spille?';

  @override
  String matchSelectedCount(int count) {
    return '$count udtaget';
  }

  @override
  String matchAvailableCount(int count) {
    return '$count til rådighed';
  }

  @override
  String get matchSelectAll => 'Udtag alle';

  @override
  String get matchFactMeet => 'Mød';

  @override
  String get matchFactKickOff => 'Kampstart';

  @override
  String get matchFactTrainingStart => 'Træning starter';

  @override
  String get matchFactPlace => 'Sted';

  @override
  String matchFactOpenMap(String place) {
    return '$place, åbn kort';
  }

  @override
  String get matchAnswerComing => 'Jeg kommer';

  @override
  String get matchAnswerCanPlay => 'Jeg kan spille';

  @override
  String get matchAnswerWaitlist => 'Venteliste';

  @override
  String get matchAnswerIn => 'Du er med';

  @override
  String get matchAnswerOut => 'Afbud';

  @override
  String get matchAnswerNotSelected => 'Ikke udtaget';

  @override
  String get matchAnswerLeaveTitle => 'Vil du melde afbud?';

  @override
  String get matchAnswerLeaveBody =>
      'Du mister din plads, og den kan gå til en anden.';

  @override
  String matchAnswerSeeWho(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count er med, se hvem',
      one: '1 er med, se hvem',
      zero: 'Ingen er med endnu',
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
  String get fineBoxInBox => 'I kassen';

  @override
  String get fineBoxWhenAllPaid => 'Når alt er betalt';

  @override
  String get seeMore => 'Se mere';

  @override
  String get statisticsTabPersonal => 'Personlig';

  @override
  String get statisticsTabTeam => 'Holdet';

  @override
  String get statisticsTabPlayers => 'Spillere';

  @override
  String get statisticsTabInForm => 'I form';

  @override
  String get statisticsYourSeason => 'Din sæson';

  @override
  String get statisticsCompare => 'Sammenlign';

  @override
  String statisticsCompareWith(String name) {
    return 'Sammenlign med $name';
  }

  @override
  String statisticsCompareRow(String label, int own, String name, int other) {
    return '$label: du har $own, $name har $other';
  }

  @override
  String get statisticsYou => 'Dig';

  @override
  String statisticsRank(int rank) {
    return 'Nr. $rank';
  }

  @override
  String statisticsRankShared(int rank) {
    return 'Delt nr. $rank';
  }

  @override
  String statisticsOnTheTeam(String rank) {
    return '$rank på holdet';
  }

  @override
  String get statisticsNobodyYet => 'Ingen på holdet endnu';

  @override
  String statisticsOutOf(int count) {
    return 'Ud af $count';
  }

  @override
  String statisticsYellowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gule',
      one: '1 gult',
    );
    return '$_temp0';
  }

  @override
  String statisticsRedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count røde',
      one: '1 rødt',
    );
    return '$_temp0';
  }

  @override
  String get statisticsYourMatches => 'Dine kampe';

  @override
  String get statisticsLegendPlayed => 'Deltog';

  @override
  String get statisticsLegendAssist => 'Assist';

  @override
  String get statisticsLegendAbsent => 'Ikke med';

  @override
  String get statisticsYouWereAbsent => 'Du var ikke med';

  @override
  String get statisticsYouPlayed => 'Du deltog';

  @override
  String statisticsGoalCount(int count) {
    return '$count mål';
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
  String get statisticsWasPlayerOfTheMatch => 'kampens spiller';

  @override
  String get statisticsFilterAll => 'Alle kampe';

  @override
  String get statisticsFilterWithYou => 'Med dig';

  @override
  String get statisticsFilterWithoutYou => 'Uden dig';

  @override
  String statisticsInMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kampe',
      one: '1 kamp',
    );
    return 'i $_temp0';
  }

  @override
  String get statisticsPoints => 'point';

  @override
  String get statisticsWon => 'vundet';

  @override
  String get statisticsDrawn => 'uafgjort';

  @override
  String get statisticsLost => 'tabt';

  @override
  String get statisticsGoalDifference => 'Målforskel';

  @override
  String get statisticsCleanSheets => 'Clean sheets';

  @override
  String get statisticsScoredAverage => 'Scoret i snit';

  @override
  String get statisticsConcededAverage => 'Lukket ind i snit';

  @override
  String get statisticsGoalsByMatch => 'Mål, kamp for kamp';

  @override
  String statisticsMatchesUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'kampe',
      one: 'kamp',
    );
    return '$_temp0';
  }

  @override
  String get statisticsScored => 'scoret';

  @override
  String get statisticsConceded => 'lukket ind';

  @override
  String statisticsChartRange(int from, int to, int total) {
    return 'Kamp $from–$to af $total';
  }

  @override
  String get statisticsChartOlder => 'Ældre kampe';

  @override
  String get statisticsChartNewer => 'Nyere kampe';

  @override
  String get statisticsPlayedAll => 'Du har været med i alle kampe.';

  @override
  String get statisticsPlayedNone => 'Du har ikke været med i en kamp endnu.';

  @override
  String get statisticsEmptyHint =>
      'Tallene kommer, når det første resultat er tastet ind.';

  @override
  String get statisticsNoneInSeason => 'Ingen endnu';

  @override
  String inFormUpTo(String points, int rank) {
    return '$points op til nr. $rank';
  }

  @override
  String inFormDownTo(String points, int rank) {
    return '$points ned til nr. $rank';
  }

  @override
  String inFormLevelWith(int rank) {
    return 'Lige med nr. $rank';
  }

  @override
  String get inFormYourLatestMatch => 'Din seneste kamp';

  @override
  String get inFormFilter => 'Filtrér ranglisten';

  @override
  String get inFormLatest => 'Seneste';

  @override
  String get inFormUpToFirst => 'Op til nr. 1';

  @override
  String get inFormFirstPlace => 'Førsteplads';

  @override
  String inFormRowLabel(String name, int rank, String points) {
    return '$name, nr. $rank, $points point. Se kampene';
  }

  @override
  String homeTwoMonths(String first, String second) {
    return '$first og $second';
  }

  @override
  String homeWeekLabel(String from, String to) {
    return '$from til $to';
  }

  @override
  String get homeEventStarted => 'I gang nu';

  @override
  String get homeCountdownDaysUnit => 'd';

  @override
  String get homeCountdownMinutesUnit => 'm';

  @override
  String homeCountdownLabel(int days, int hours, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dage',
      one: '1 dag',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours timer',
      one: '1 time',
    );
    String _temp2 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutter',
      one: '1 minut',
    );
    return 'Om $_temp0, $_temp1 og $_temp2';
  }

  @override
  String homeOpenEvent(String event, String date) {
    return '$event, $date. Se mere';
  }

  @override
  String matchVersus(String home, String away) {
    return '$home mod $away';
  }

  @override
  String get homeTasksTitle => 'Mangler fra dig';

  @override
  String homeTaskResult(String opponent) {
    return 'Resultat mod $opponent';
  }

  @override
  String homeTaskDebt(String amount) {
    return 'Du skylder $amount';
  }

  @override
  String homeTaskFines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bøder',
      one: '1 bøde',
    );
    return '$_temp0';
  }

  @override
  String get homeTaskPay => 'Betal';

  @override
  String homeTaskJoin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spillere vil med på holdet',
      one: '1 spiller vil med på holdet',
    );
    return '$_temp0';
  }

  @override
  String get homeTaskJoinHint => 'Venter på godkendelse';

  @override
  String get homeTaskReply => 'Svar';

  @override
  String get homePersonalStats => 'Personlig statistik';

  @override
  String homeVotesOf(int votes, int total) {
    return '$votes af $total stemmer';
  }

  @override
  String get homeStatGoals => 'Mål';

  @override
  String get homeStatAssists => 'Assists';

  @override
  String get homeStatForm => 'I form';

  @override
  String get homeStatRank => 'Placering';

  @override
  String get homeStatMatches => 'Kampe';

  @override
  String get homeStatVotes => 'Stemmer';

  @override
  String homeStatVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stemmer',
      one: 'Stemme',
    );
    return '$_temp0';
  }

  @override
  String get homeStatCards => 'Kort';

  @override
  String homeRank(int rank) {
    return 'Nr. $rank på holdet';
  }

  @override
  String homeRankShared(int rank) {
    return 'Delt nr. $rank på holdet';
  }

  @override
  String get homeYourStatistics => 'Din statistik';

  @override
  String homeUnitGoals(int count) {
    return 'mål';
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
      other: 'kampe',
      one: 'kamp',
    );
    return '$_temp0';
  }

  @override
  String homeUnitVotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'stemmer',
      one: 'stemme',
    );
    return '$_temp0';
  }

  @override
  String homeUnitCards(int count) {
    return 'kort';
  }

  @override
  String homeUnitYellowCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'gule kort',
      one: 'gult kort',
    );
    return '$_temp0';
  }

  @override
  String homeUnitRedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'røde kort',
      one: 'rødt kort',
    );
    return '$_temp0';
  }

  @override
  String get homeNoRedCards => 'Ingen røde';

  @override
  String get homeNoYellowCards => 'Ingen gule';

  @override
  String get homeNoCards => 'Hverken gule eller røde';

  @override
  String homeCardsSplit(int yellow, int red) {
    String _temp0 = intl.Intl.pluralLogic(
      yellow,
      locale: localeName,
      other: '$yellow gule',
      one: '1 gult',
    );
    String _temp1 = intl.Intl.pluralLogic(
      red,
      locale: localeName,
      other: '$red røde',
      one: '1 rødt',
    );
    return '$_temp0 og $_temp1';
  }

  @override
  String get homeFormSeason => 'I form i sæsonen';

  @override
  String homeRankNumber(int rank) {
    return '$rank.';
  }

  @override
  String get homeRankUnit => 'plads';

  @override
  String homeMatchesOfTeam(int total) {
    return 'Ud af holdets $total';
  }

  @override
  String homePlayerOfTheMatchTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gange kampens spiller',
      one: '1 gang kampens spiller',
    );
    return '$_temp0';
  }

  @override
  String get homeFineBox => 'Bødekassen';

  @override
  String matchListToday(String date) {
    return 'I dag, $date';
  }

  @override
  String matchListTomorrow(String date) {
    return 'I morgen, $date';
  }

  @override
  String get matchListResult => 'Resultat';

  @override
  String matchListMeet(String time) {
    return 'mød $time';
  }

  @override
  String matchAnswerDoneMeet(String time, String place) {
    return 'Mød kl. $time, $place';
  }

  @override
  String matchAnswerDoneStart(String time, String place) {
    return 'Vi starter kl. $time, $place';
  }

  @override
  String get matchAnswerDoneAvailable => 'Du får besked, når holdet er udtaget';

  @override
  String get matchAnswerDoneOut => 'Holdlederen kan se det nu';

  @override
  String get matchAnswerDoneWaitlist => 'Du er på ventelisten';

  @override
  String matchAnswerDoneWaitlistPlace(int position) {
    return 'Du er nr. $position og rykker op, hvis nogen melder afbud';
  }

  @override
  String get matchAnswerSaveFailed => 'Dit svar kunne ikke gemmes. Prøv igen.';

  @override
  String get matchAnswerYesCanPlay => 'Ja, jeg kan spille';

  @override
  String get afterMatchScoreTitle => 'Hvordan gik det?';

  @override
  String afterMatchScoreMatch(String home, String away, String date) {
    return '$home mod $away, $date';
  }

  @override
  String afterMatchMoreGoals(String team) {
    return 'Flere mål til $team';
  }

  @override
  String afterMatchFewerGoals(String team) {
    return 'Færre mål til $team';
  }

  @override
  String afterMatchSaveScore(String score) {
    return 'Gem $score';
  }

  @override
  String afterMatchProgress(int step) {
    return 'Trin $step af 3';
  }

  @override
  String get afterMatchScorerTitle => 'Hvem scorede?';

  @override
  String get afterMatchScorerHint => 'Vælg målscoreren, ét mål ad gangen.';

  @override
  String get afterMatchAssistTitle => 'Hvem lagde op?';

  @override
  String afterMatchAssistHint(String name) {
    return '$name scorede. Tryk på den, der lagde op.';
  }

  @override
  String afterMatchGoalOf(int number, int total) {
    return 'Mål $number af $total';
  }

  @override
  String afterMatchGoalsGiven(int given, int total) {
    return '$given af $total mål';
  }

  @override
  String afterMatchGoalWithAssist(String scorer, String assist) {
    return '$scorer, assist $assist';
  }

  @override
  String afterMatchGoalNoAssist(String scorer) {
    return '$scorer, ingen assist';
  }

  @override
  String afterMatchBallGiven(int number, String goal) {
    return 'Mål $number: $goal. Ret målet';
  }

  @override
  String afterMatchBallEmpty(int number) {
    return 'Mål $number mangler målscorer';
  }

  @override
  String afterMatchTooManyGoals(int given, int total, int extra) {
    String _temp0 = intl.Intl.pluralLogic(
      extra,
      locale: localeName,
      other: '$extra',
      one: 'ét',
    );
    return '$given mål har en målscorer, men I scorede $total. Tag $_temp0 væk.';
  }

  @override
  String get afterMatchUndo => 'Fortryd';

  @override
  String get afterMatchLaterHint => 'Minut og kort kan tilføjes bagefter.';

  @override
  String get afterMatchContinue => 'Fortsæt';

  @override
  String afterMatchContinueUnnamed(int count) {
    return 'Fortsæt, $count mål uden navn';
  }

  @override
  String get afterMatchNoAssist => 'Ingen assist';

  @override
  String get afterMatchSkipAssists => 'Spring over for resten af målene';

  @override
  String get afterMatchAskAssists => 'Spørg om assists igen';

  @override
  String get afterMatchRemoveGoal => 'Fjern målet';

  @override
  String get afterMatchVoteTitle => 'Kampens spiller?';

  @override
  String get afterMatchVoteHint =>
      'Tag runden i omklædningsrummet. Ét tryk er én stemme.';

  @override
  String get afterMatchSkip => 'Spring over';

  @override
  String afterMatchCrown(String name) {
    return 'Kår $name';
  }

  @override
  String afterMatchCrownMany(int count) {
    return 'Kår $count spillere';
  }

  @override
  String get afterMatchPickPlayer => 'Vælg en spiller';

  @override
  String afterMatchAnd(String first, String second) {
    return '$first og $second';
  }

  @override
  String afterMatchWin(String opponent) {
    return 'Sejr mod $opponent';
  }

  @override
  String afterMatchLoss(String opponent) {
    return 'Nederlag mod $opponent';
  }

  @override
  String afterMatchDraw(String opponent) {
    return 'Uafgjort mod $opponent';
  }

  @override
  String afterMatchWinners(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kampens spillere',
      one: 'Kampens spiller',
    );
    return '$_temp0';
  }

  @override
  String get afterMatchGoals => 'Mål';

  @override
  String get afterMatchAssists => 'Assist';

  @override
  String get afterMatchGiveFines => 'Giv bøder';

  @override
  String get afterMatchDone => 'Færdig';

  @override
  String get afterMatchPlayersFailed =>
      'Resultatet er gemt, men spillerne kunne ikke hentes. Prøv igen.';

  @override
  String get afterMatchGoalsFailed => 'Målene kunne ikke gemmes. Prøv igen.';

  @override
  String get afterMatchGoalsFromOthers =>
      'En anden har også tilføjet mål til kampen. Se dem igennem.';

  @override
  String get afterMatchVoteFailed => 'Stemmerne kunne ikke gemmes. Prøv igen.';

  @override
  String get afterMatchVoteFromOthers =>
      'En anden har allerede gemt stemmer. Du ser dem her og kan rette dem.';

  @override
  String get afterMatchLeaveTitle => 'Luk uden at gemme?';

  @override
  String get afterMatchLeaveBody => 'Det, du ikke har gemt endnu, går tabt.';

  @override
  String get afterMatchStay => 'Bliv her';

  @override
  String get afterMatchLeave => 'Luk';

  @override
  String matchVotesOf(int votes, int total) {
    return '$votes af $total stemmer';
  }

  @override
  String get matchTeamTitle => 'Holdet';

  @override
  String get matchTimelineEdit => 'Rediger';

  @override
  String get matchTimelineEditDone => 'Færdig';

  @override
  String matchTimelineAssist(String name) {
    return 'Assist: $name';
  }

  @override
  String get matchTeamEmpty => 'Ingen er registreret på kampen.';

  @override
  String get fineYou => 'Dig';

  @override
  String get fineToday => 'i dag';

  @override
  String get fineYesterday => 'i går';

  @override
  String fineOwe(String amount) {
    return 'Du skylder $amount';
  }

  @override
  String fineUnpaidCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ubetalte bøder',
      one: '1 ubetalt bøde',
    );
    return '$_temp0';
  }

  @override
  String get finePayWithMobilePay => 'Betal med MobilePay';

  @override
  String get finePayTitle => 'Betal bøder';

  @override
  String get fineUnpaid => 'Mangler';

  @override
  String get fineTeamBox => 'Holdets kasse';

  @override
  String get fineYours => 'Dine bøder';

  @override
  String get fineOthers => 'Andres bøder';

  @override
  String get fineOthersOwing => 'Andre der mangler at betale';

  @override
  String get fineOthersPaid => 'Alle andre har betalt';

  @override
  String get fineRecent => 'Seneste bøder';

  @override
  String get fineRemind => 'Påmind';

  @override
  String get fineReminded => 'Sendt';

  @override
  String fineRemindPlayer(String name) {
    return 'Påmind $name';
  }

  @override
  String get fineRemindFailed => 'Påmindelsen kunne ikke sendes. Prøv igen.';

  @override
  String get fineMarkPaidShort => 'Marker betalt';

  @override
  String get fineShowFewer => 'Vis færre';

  @override
  String get fineAdministration => 'Administration';

  @override
  String get fineLinkTitle => 'MobilePay-link';

  @override
  String get fineLinkSubtitle => 'Hvor bøderne betales';

  @override
  String get fineLinkIntro =>
      'Spillerne kommer hertil, når de trykker på Betal.';

  @override
  String get fineLinkLabel => 'Holdets link';

  @override
  String get fineLinkHint => 'Indsæt linket fra MobilePay';

  @override
  String get fineLinkHelp => 'Find det i MobilePay under holdets Box';

  @override
  String get fineLinkWrongHost => 'Linket skal være fra mobilepay.dk';

  @override
  String get fineLinkSave => 'Gem link';

  @override
  String get fineLinkSaveFailed => 'Linket kunne ikke gemmes. Prøv igen.';

  @override
  String get fineLinkSaved => 'Linket er gemt';

  @override
  String get fineLinkSavedBody => 'Nye betalinger går hertil';

  @override
  String get fineLinkBack => 'Tilbage til Bødekassen';

  @override
  String get fineTypesTitle => 'Bødetyper';

  @override
  String get fineTypesIntro =>
      'Tryk på en bøde for at ændre prisen. Det gælder kun nye bøder.';

  @override
  String fineTypesCount(int count, String price) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count typer',
      one: '1 type',
    );
    return '$_temp0, $price';
  }

  @override
  String fineTypesPriceRange(int min, int max) {
    return '$min til $max kr.';
  }

  @override
  String get fineTypesNone => 'Ingen endnu';

  @override
  String get fineTypeNew => 'Ny bødetype';

  @override
  String get fineTypeNameLabel => 'Hvad er bøden for?';

  @override
  String get fineTypeNameHint => 'F.eks. glemt bold';

  @override
  String get fineTypeAdd => 'Tilføj';

  @override
  String get fineTypePrice => 'Pris i kroner';

  @override
  String get finePriceLess => '5 kroner mindre';

  @override
  String get finePriceMore => '5 kroner mere';

  @override
  String fineTypeDeleted(String title) {
    return '$title er slettet';
  }

  @override
  String get fineTypePriceFailed => 'Prisen kunne ikke gemmes. Prøv igen.';

  @override
  String get fineTypeCreateFailed =>
      'Bødetypen kunne ikke oprettes. Prøv igen.';

  @override
  String get fineTypeExists => 'Den bødetype findes allerede.';

  @override
  String get fineUndo => 'Fortryd';

  @override
  String get fineAdminsTitle => 'Bødeadmins';

  @override
  String get fineAdminsIntro =>
      'De kan give bøder, markere dem som betalt og ændre MobilePay-linket.';

  @override
  String get fineAdminBadge => 'Bødeadmin';

  @override
  String get fineAdminsSaveFailed => 'Ændringen kunne ikke gemmes. Prøv igen.';

  @override
  String fineNamesTwo(String first, String last) {
    return '$first og $last';
  }

  @override
  String fineNamesMore(String names, int count) {
    return '$names og $count andre';
  }

  @override
  String get fineDepositSubtitle => 'Læg penge i kassen';

  @override
  String get fineWithdrawSubtitle => 'Når I bruger af kassen';

  @override
  String get fineSpendingTitle => 'Udgifter';

  @override
  String get fineSpendingSubtitle => 'Hvad pengene er gået til';

  @override
  String get fineSpendingEmpty => 'I har ikke brugt af kassen endnu.';

  @override
  String get fineGiveTitle => 'Giv bøder';

  @override
  String get fineGivePickFine => 'Vælg en bøde';

  @override
  String get fineGivePickPlayers => 'Vælg spillere';

  @override
  String get fineGiveWho => 'Hvem får den?';

  @override
  String fineGiveButton(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bøder',
      one: '1 bøde',
    );
    return 'Giv $_temp0, $amount';
  }

  @override
  String get fineGiveAddNote => 'Tilføj note';

  @override
  String get fineGiveFailed => 'Bøderne kunne ikke gives. Prøv igen.';

  @override
  String fineGivePartlyFailed(String fines) {
    return '$fines blev ikke givet. Resten er givet. Prøv igen.';
  }

  @override
  String fineGivenTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bøder er givet',
      one: '1 bøde er givet',
    );
    return '$_temp0';
  }

  @override
  String fineGivenBody(String amount) {
    return '$amount i alt. Spillerne får besked om lidt.';
  }

  @override
  String get fineGiveUndoFailed =>
      'Nogle af bøderne kunne ikke fortrydes. Prøv igen.';

  @override
  String get fineDone => 'Færdig';

  @override
  String get fineAdminsSubtitle => 'Hvem der må give bøder';

  @override
  String get squadEditPlayer => 'Rediger';

  @override
  String get startProgress => 'Fremgang';

  @override
  String get startShowPassword => 'Vis adgangskode';

  @override
  String get startHidePassword => 'Skjul adgangskode';

  @override
  String startInvitedTitle(String team) {
    return '$team har en plads til dig';
  }

  @override
  String get startInvitedText =>
      'Opret en konto, så er du på holdet med det samme.';

  @override
  String get startTakePlace => 'Tag pladsen';

  @override
  String get startHaveAccount => 'Jeg har allerede en konto';

  @override
  String get startLoginTitle => 'Velkommen tilbage';

  @override
  String get startNewHere => 'Ny i Kopa? Opret konto';

  @override
  String get startEmailHint => 'navn@eksempel.dk';

  @override
  String get startNameTitle => 'Hvad hedder du?';

  @override
  String get startNameHint => 'Fornavn og efternavn';

  @override
  String startAccountTitle(String name) {
    return 'Hej $name. Lav dit login';
  }

  @override
  String get startPasswordRule => 'Mindst 6 tegn';

  @override
  String get startChooseTitle => 'Har du allerede et hold?';

  @override
  String get startSearchTitle => 'Find dit hold';

  @override
  String get startSearchHint => 'Holdets navn';

  @override
  String startTeamPlayers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spillere',
      one: '1 spiller',
    );
    return '$_temp0';
  }

  @override
  String startTeamLeaderName(String name) {
    return 'Holdleder $name';
  }

  @override
  String get startPositionTitle => 'Hvor spiller du?';

  @override
  String get startPositionHint => 'Tryk på din plads';

  @override
  String get startSendRequest => 'Send anmodning';

  @override
  String get startCreateTeam => 'Opret holdet';

  @override
  String get startEnterTeam => 'Gå ind på holdet';

  @override
  String get startTeamTitle => 'Hvad hedder holdet?';

  @override
  String get startTeamHint => 'Skriv holdets navn';

  @override
  String get startTeamFormat => 'Spillere på banen';

  @override
  String get startDbuTitle => 'Hent holdet fra DBU';

  @override
  String get startDbuText => 'Log ind hos DBU, så henter vi holdets data.';

  @override
  String get startLogoTitle => 'Giv holdet et mærke';

  @override
  String get teamColorGreen => 'Grøn';

  @override
  String get teamColorBlue => 'Blå';

  @override
  String get teamColorRed => 'Rød';

  @override
  String get teamColorOrange => 'Orange';

  @override
  String get teamColorYellow => 'Gul';

  @override
  String get teamColorBlack => 'Sort';

  @override
  String get teamColorCurrent => 'Nuværende farve';

  @override
  String get teamShapeCircle => 'Cirkel';

  @override
  String get teamShapeSquare => 'Firkant';

  @override
  String get teamShapeShield => 'Skjold';

  @override
  String get teamShapeRounded => 'Rundet';

  @override
  String get teamPatternSolid => 'Ensfarvet';

  @override
  String get teamPatternVertical => 'Lodret';

  @override
  String get teamPatternHorizontal => 'Vandret';

  @override
  String get teamPatternGradient => 'Toning';

  @override
  String get startWaitTitle => 'Du er næsten på holdet';

  @override
  String startWaitText(String leader, String team) {
    return '$leader fra $team skal lige sige ja. Du får besked, så snart det sker.';
  }

  @override
  String startWaitTextTeam(String team) {
    return 'Holdlederen for $team skal lige sige ja. Du får besked, så snart det sker.';
  }

  @override
  String get startUndoRequest => 'Fortryd anmodning';

  @override
  String get startRequestGone =>
      'Din anmodning blev ikke godkendt. Find dit hold igen, eller spørg holdlederen om et link.';

  @override
  String startJoinedTitle(String name) {
    return 'Velkommen på holdet, $name';
  }

  @override
  String startFirstMatch(String day, String opponent, String time) {
    return 'Din første kamp er $day mod $opponent. Mød kl. $time.';
  }

  @override
  String startFirstMatchKickOff(String day, String opponent, String time) {
    return 'Din første kamp er $day mod $opponent. Kampstart kl. $time.';
  }

  @override
  String get startNoMatchYet =>
      'Holdets kampe dukker op i Kopa, så snart de er lagt ind.';

  @override
  String get startGoToTeam => 'Gå til holdet';

  @override
  String get startShareTitle => 'Din trøje hænger klar';

  @override
  String startShareText(String team) {
    return 'Del linket, så fylder $team resten af knagerne.';
  }

  @override
  String get matchTeamYou => 'Dig';

  @override
  String get matchTeamFull => 'Fyldt';

  @override
  String get matchTeamLeadersOnly => 'Kun ledere ser det';

  @override
  String matchTeamSignedUpCount(int count) {
    return '$count tilmeldt';
  }

  @override
  String matchTeamPlaces(int count, int max) {
    return '$count af $max pladser';
  }

  @override
  String get matchTeamPick => 'Udtag hold';

  @override
  String get matchTeamEdit => 'Ret hold';

  @override
  String get matchTeamShow => 'Vis for alle';

  @override
  String get matchTeamNobodyYet => 'Ingen er med endnu.';

  @override
  String get matchTeamNudge => 'Skub';

  @override
  String get matchTeamNudgeLabel => 'Skub til dem, der mangler svar';

  @override
  String get matchTeamNudged => 'Sendt';

  @override
  String get matchTeamNudgeFailed => 'Skubbet kunne ikke sendes. Prøv igen.';

  @override
  String matchTeamRowNames(String label, String names) {
    return '$label: $names';
  }

  @override
  String get pickTeamSelected => 'udtaget';

  @override
  String pickTeamOf(int count) {
    return 'af $count til rådighed';
  }

  @override
  String get pickTeamClear => 'Fjern alle';

  @override
  String pickTeamCannot(String names) {
    return 'Kan ikke vælges: $names';
  }

  @override
  String pickTeamNoAnswer(String name) {
    return '$name (mangler svar)';
  }

  @override
  String pickTeamDeclined(String name) {
    return '$name (afbud)';
  }

  @override
  String get pickTeamOtherLine => 'Uden position';

  @override
  String pickTeamAdd(String name) {
    return 'Udtag $name';
  }

  @override
  String pickTeamRemove(String name) {
    return 'Fjern $name';
  }

  @override
  String get pickTeamShow => 'Vis holdet for alle';

  @override
  String get pickTeamShowOn => 'Alle får besked, når du gemmer';

  @override
  String get pickTeamShowAlready => 'Alle kan se holdet';

  @override
  String get pickTeamShowOff => 'Kun ledere kan se hele holdet';

  @override
  String pickTeamSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gem $count spillere',
      one: 'Gem 1 spiller',
    );
    return '$_temp0';
  }

  @override
  String get pickTeamSaveNone => 'Vælg mindst én';

  @override
  String get pickTeamNobody => 'Ingen er til rådighed endnu.';

  @override
  String get pickTeamFailed => 'Holdet kunne ikke gemmes. Prøv igen.';

  @override
  String get pickTeamUnsaved => 'Du har ikke gemt holdet';

  @override
  String get matchTasksWhenPicked => 'Når holdet er udtaget';

  @override
  String get matchLineupTitle => 'Opstilling';

  @override
  String get matchLineupPickFirst => 'Udtag holdet først';

  @override
  String get matchLineupWaitingTeam => 'Venter på holdet';

  @override
  String get matchLineupNone => 'Ingen opstilling endnu';

  @override
  String matchLineupBench(String names) {
    return 'På bænken: $names';
  }

  @override
  String get matchMenuEditLineup => 'Ret opstilling';

  @override
  String get matchMenuShowLineup => 'Vis opstilling for alle';

  @override
  String get matchMenuHideLineup => 'Skjul opstilling';

  @override
  String get matchMenuHideTeam => 'Skjul hold';

  @override
  String get matchMenuClose => 'Luk menuen';

  @override
  String get uiYellowCards => 'Gule kort';

  @override
  String get uiRedCards => 'Røde kort';

  @override
  String get matchEnterResult => 'Indtast';

  @override
  String get matchRegisterResult => 'Registrer kampens resultat';

  @override
  String pickTeamWithdrew(String names) {
    return '$names har meldt afbud og er ikke på holdet.';
  }

  @override
  String get fineBoxDepositFailed => 'Beløbet blev ikke indbetalt. Prøv igen.';
}
