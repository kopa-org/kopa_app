import 'package:kopa/component/adaptive/app_action_sheet.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/future_handler.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/model/create_user_fine_command.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';

class AssignFinesModal extends StatefulWidget {
  const AssignFinesModal({super.key});

  @override
  State<AssignFinesModal> createState() => _AssignFinesModalState();
}

class _AssignFinesModalState extends State<AssignFinesModal> {
  late Future<Map<String, dynamic>> fineTypesAndSquadData;
  List<Map<String, dynamic>> fineTypesExpanded = [];
  Map<int, Map<int, bool>> selectedUsers = {};
  Map<String, String> userFinePrices = {};
  Map<String, String> userFineNotes = {};

  /// Recent matches the fines can be linked to, newest first.
  List<MatchDetails> _recentMatches = [];
  MatchDetails? _selectedMatch;

  @override
  void initState() {
    super.initState();
    fineTypesAndSquadData = _fetchFineTypesAndSquad();
  }

  Future<Map<String, dynamic>> _fetchFineTypesAndSquad() async {
    final squad = await UsersRepository.getSquad();
    final fineTypeDetailsList = await FinesRepository.getFineTypes();
    _recentMatches = await _loadRecentMatches();
    // Fines are usually handed out right after a match, so preselect it.
    final latest = _recentMatches.firstOrNull;
    if (latest != null &&
        DateTime.now().difference(latest.date) < const Duration(days: 3)) {
      _selectedMatch = latest;
    }

    fineTypesExpanded = (fineTypeDetailsList as List<dynamic>).map((fine) {
      selectedUsers[fine.id] = {};
      return {
        'id': fine.id,
        'name': fine.title,
        'price': fine.defaultAmount,
        'expanded': false,
      };
    }).toList();

    return {
      'squad': squad,
      'fineTypeDetails': fineTypeDetailsList,
    };
  }

  /// Matches that have started, newest first. Linking a match is optional, so
  /// a failed lookup just leaves the picker empty.
  static Future<List<MatchDetails>> _loadRecentMatches() async {
    try {
      final now = DateTime.now();
      final matches = await MatchRepository.getMatchSummaries();
      return matches
          .where((match) => match.isMatch && match.date.isBefore(now))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      return [];
    }
  }

  String _matchLabel(MatchDetails match) {
    final ownTeamName =
        context.read<AuthCubit>().state.user?.teamDetails?.title;
    final opponent = match.opponentName(ownTeamName);
    final date = DateHelper.getFormattedShortWeekdayDate(match.date);
    return opponent == null || opponent.isEmpty ? date : '$opponent · $date';
  }

  Future<void> _pickMatch() async {
    const noMatch = -1;
    final l10n = AppLocalizations.of(context)!;
    // Dismissing the sheet returns null and keeps the current choice.
    final pickedId = await showAppActionSheet<int>(
      context: context,
      title: l10n.fineAssignPickMatch,
      cancelLabel: l10n.fineBoxDeleteCancel,
      actions: [
        AppSheetAction(value: noMatch, label: l10n.fineAssignNoMatch),
        for (final match in _recentMatches.take(8))
          AppSheetAction(
            value: match.id,
            label: _matchLabel(match),
            isSelected: match.id == _selectedMatch?.id,
          ),
      ],
    );
    if (pickedId == null || !mounted) return;
    setState(() {
      _selectedMatch =
          _recentMatches.where((match) => match.id == pickedId).firstOrNull;
    });
  }

  Widget _buildMatchPicker(AppColors appColors) {
    final l10n = AppLocalizations.of(context)!;
    final selected = _selectedMatch;

    return CupertinoListSection.insetGrouped(
      backgroundColor: appColors.background,
      children: [
        CupertinoListTile(
          key: const ValueKey('assign-fine-match'),
          backgroundColor: appColors.surface,
          leading:
              Icon(CupertinoIcons.sportscourt, color: appColors.textSecondary),
          title: Text(l10n.fineAssignMatchLabel),
          additionalInfo: Text(
            selected == null ? l10n.fineAssignNoMatch : _matchLabel(selected),
          ),
          trailing: const CupertinoListTileChevron(),
          onTap: _pickMatch,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        theme.extension<AppTextStyles>() ?? AppTextStyles.light;

    return PageScaffold(
      title: AppLocalizations.of(context)!.uiAssignFines,
      showBackButton: false,
      backgroundColor: appColors.background,
      leading: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => Navigator.pop(context, false),
        child: Icon(CupertinoIcons.clear, color: appColors.textPrimary),
      ),
      trailing: [
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () async {
            var wereUserFinesCreated = await addFines(context);
            if (wereUserFinesCreated && context.mounted) {
              Navigator.pop(context, wereUserFinesCreated);
            }
          },
          child: Text(
            AppLocalizations.of(context)!.matchTasksCreateConfirm,
            style: appTextStyles.bodyBold.copyWith(color: appColors.primary),
          ),
        ),
      ],
      body: SingleChildScrollView(
        child: FutureHandler<Map<String, dynamic>>(
            future: fineTypesAndSquadData,
            onRetry: () => setState(() {
                  fineTypesAndSquadData = _fetchFineTypesAndSquad();
                }),
            noDataFoundMessage:
                AppLocalizations.of(context)!.uiNoFineTypesFound,
            onSuccess: (context, data) {
              var squad = data['squad'] as List<UserDetails>;

              if (fineTypesExpanded.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      AppLocalizations.of(context)!.uiNoFineTypesFound,
                      style: appTextStyles.sectionHeader
                          .copyWith(color: appColors.textSecondary),
                    ),
                  ),
                );
              }
              final fineTypeSection = CupertinoListSection.insetGrouped(
                backgroundColor: appColors.background,
                dividerMargin: 0,
                additionalDividerMargin: 0,
                children: fineTypesExpanded.asMap().entries.map((entry) {
                  int index = entry.key;
                  var fine = entry.value;

                  return Column(
                    children: [
                      GestureDetector(
                        onTap: () => toggleExpansion(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 16),
                          color: appColors.surface,
                          child: Row(
                            children: [
                              AnimatedRotation(
                                duration: const Duration(milliseconds: 300),
                                turns: fine['expanded'] ? -0.5 : 0,
                                curve: Curves.easeInOut,
                                child: Icon(CupertinoIcons.chevron_down,
                                    color: appColors.textSecondary),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  fine['name'],
                                  style: appTextStyles.bodyBold,
                                ),
                              ),
                              SizedBox(
                                width: 80,
                                child: CupertinoTextField(
                                  placeholder: fine['price'].toString(),
                                  placeholderStyle:
                                      TextStyle(color: appColors.divider),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  onTapOutside: (_) => FocusManager
                                      .instance.primaryFocus
                                      ?.unfocus(),
                                  onChanged: (value) {
                                    setState(() {
                                      fine['price'] = value;
                                    });
                                  },
                                  decoration: BoxDecoration(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(5.0)),
                                  ),
                                  inputFormatters: [_FinePriceInputFormatter()],
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text('kr.', style: appTextStyles.body),
                            ],
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: fine['expanded']
                            ? Container(
                                color: appColors.surface,
                                margin: const EdgeInsets.only(
                                    top: 1, left: 0, right: 0, bottom: 0),
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  children: squad.map((user) {
                                    return Builder(
                                      builder: (context) {
                                        return GestureDetector(
                                          onTap: () {
                                            toggleUserSelection(
                                                fine['id'], user.id);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 8, horizontal: 16),
                                            child: Column(
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        user.name,
                                                        style:
                                                            appTextStyles.body,
                                                      ),
                                                    ),
                                                    Container(
                                                      width: 22,
                                                      height: 22,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: selectedUsers[fine[
                                                                        'id']]![
                                                                    user.id] ==
                                                                true
                                                            ? appColors.black
                                                            : appColors.surface,
                                                        border: selectedUsers[fine[
                                                                        'id']]![
                                                                    user.id] ==
                                                                true
                                                            ? null
                                                            : Border.all(
                                                                color: appColors
                                                                    .grey4,
                                                                width: 2,
                                                              ),
                                                      ),
                                                      child: selectedUsers[fine[
                                                                      'id']]![
                                                                  user.id] ==
                                                              true
                                                          ? Icon(
                                                              CupertinoIcons
                                                                  .checkmark,
                                                              color: appColors
                                                                  .surface,
                                                              size: 16)
                                                          : null,
                                                    ),
                                                  ],
                                                ),
                                                if (selectedUsers[fine['id']]![
                                                        user.id] ==
                                                    true) ...[
                                                  const SizedBox(height: 10),
                                                  GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () {},
                                                    child: CupertinoTextField(
                                                      placeholder:
                                                          AppLocalizations.of(
                                                                  context)!
                                                              .uiAddNoteOptional,
                                                      minLines: 1,
                                                      maxLines: 3,
                                                      textInputAction:
                                                          TextInputAction.done,
                                                      onChanged: (value) {
                                                        userFineNotes[
                                                                fineUserKey(
                                                                    fine['id'],
                                                                    user.id)] =
                                                            value;
                                                      },
                                                      decoration: BoxDecoration(
                                                        color: appColors
                                                            .background,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 12,
                                                        vertical: 10,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                                if (user.id !=
                                                    squad.map((x) => x.id).last)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 12.0),
                                                    child: Divider(
                                                        color:
                                                            appColors.divider,
                                                        thickness: 1,
                                                        height: 1),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  }).toList(),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  );
                }).toList(),
              );

              return Column(
                children: [
                  if (_recentMatches.isNotEmpty) _buildMatchPicker(appColors),
                  fineTypeSection,
                ],
              );
            }),
      ),
    );
  }

  void toggleExpansion(int index) {
    setState(() {
      fineTypesExpanded[index]['expanded'] =
          !fineTypesExpanded[index]['expanded'];
    });
  }

  void toggleUserSelection(int fineId, int userId) {
    final isSelected = selectedUsers[fineId]![userId] ?? false;

    setState(() {
      selectedUsers[fineId]![userId] = !isSelected;
      if (isSelected) {
        userFineNotes.remove(fineUserKey(fineId, userId));
      }
    });
  }

  String fineUserKey(int fineId, int userId) => '$fineId:$userId';

  Future<bool> addFines(BuildContext context) async {
    List<CreateUserFineCommand> createUserFineCommand = [];
    for (var fine in fineTypesExpanded) {
      var selectedUsersIds = selectedUsers[fine['id']]!
          .entries
          .where((entry) => entry.value)
          .map((entry) => entry.key)
          .toList();
      for (var userId in selectedUsersIds) {
        createUserFineCommand.add(CreateUserFineCommand(
          userId: userId.toString(),
          fineTypeId: fine['id'].toString(),
          owedAmount: fine['price'].toString(),
          note: userFineNotes[fineUserKey(fine['id'], userId)],
          matchId: _selectedMatch?.id,
        ));
      }
    }

    if (createUserFineCommand.isEmpty) {
      showAdaptiveDialog(
        context: context,
        builder: (context) => AlertDialog.adaptive(
          title: Text(AppLocalizations.of(context)!.matchPollErrorTitle),
          content: Text(
              AppLocalizations.of(context)!.uiNoFinesWereAssignedPleaseChoose),
          actions: <Widget>[
            AppDialogAction(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Ok'),
            ),
          ],
        ),
      );
      return false;
    }

    await FinesRepository.addFineForUsers(createUserFineCommand);
    AppAnalytics.logEvent(
      'fine_assigned',
      parameters: {'fine_count': createUserFineCommand.length},
    );
    return true;
  }
}

class _FinePriceInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final newText = newValue.text;
    String formattedText = newText.replaceAll(',', '.');
    if (formattedText.isEmpty) {
      return newValue;
    }
    final regex = RegExp(r'^\d{0,4}(\.\d{0,2})?$');
    if (regex.hasMatch(formattedText)) {
      return newValue.copyWith(text: formattedText);
    }
    return oldValue;
  }
}
