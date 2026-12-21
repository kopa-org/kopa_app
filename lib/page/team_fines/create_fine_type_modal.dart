import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';

class CreateFineTypeModal extends StatefulWidget {
  final List<FineTypeDetails> fineTypeDetailsList;

  const CreateFineTypeModal({super.key, required this.fineTypeDetailsList});

  @override
  State<CreateFineTypeModal> createState() => _CreateFineTypeModalState();
}

class _CreateFineTypeModalState extends State<CreateFineTypeModal> {
  late TextEditingController _titleController;
  late TextEditingController _defaultAmountController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _defaultAmountController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _defaultAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        theme.extension<AppTextStyles>() ?? AppTextStyles.light;

    return PageScaffold(
        title: AppLocalizations.of(context)!.fineBoxCreateFineType,
        showBackButton: false,
        backgroundColor: appColors.background,
        leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.pop(context, false),
            child: Icon(CupertinoIcons.clear, color: appColors.textPrimary)),
        trailing: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () async {
              var wasFineTypeCreated = await createFineType(context);
              if (wasFineTypeCreated && context.mounted) {
                Navigator.pop(context, wasFineTypeCreated);
              }
            },
            child: Text(
              AppLocalizations.of(context)!.matchTasksCreateConfirm,
              style: appTextStyles.bodyBold.copyWith(color: appColors.primary),
            ),
          ),
        ],
        body: SafeArea(
          child: Form(
              autovalidateMode: AutovalidateMode.always,
              onChanged: () {
                final context = FocusManager.instance.primaryFocus?.context;
                if (context != null) {
                  Form.maybeOf(context)?.save();
                }
              },
              child: CupertinoFormSection.insetGrouped(
                  backgroundColor: appColors.background,
                  header: const Text(''),
                  children: <Widget>[
                    CupertinoFormRow(
                      prefix: Text(AppLocalizations.of(context)!.uiTitle,
                          style: appTextStyles.bodyBold),
                      child: CupertinoTextFormFieldRow(
                        placeholder:
                            AppLocalizations.of(context)!.uiEGArrivedLate,
                        validator: (String? value) =>
                            validateTitleOfFineTypeInput(value),
                        keyboardType: TextInputType.name,
                        controller: _titleController,
                        maxLength: 255,
                        style: appTextStyles.body,
                      ),
                    ),
                    CupertinoFormRow(
                      prefix: Text(
                          AppLocalizations.of(context)!
                              .fineBoxWithdrawAmountHint,
                          style: appTextStyles.bodyBold),
                      child: CupertinoTextFormFieldRow(
                        placeholder: AppLocalizations.of(context)!.uiEG100,
                        validator: (String? value) =>
                            validateDefaultAmountInput(value),
                        keyboardType: TextInputType.number,
                        controller: _defaultAmountController,
                        style: appTextStyles.body,
                      ),
                    ),
                  ])),
        ));
  }

  String? validateTitleOfFineTypeInput(String? value) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.of(context)!.uiEnterATitleForTheFine;
    }

    return null;
  }

  String? validateDefaultAmountInput(String? value) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.of(context)!.uiEnterTheDefaultAmountForThe;
    }

    return null;
  }

  Future<bool> createFineType(BuildContext context) async {
    var fineTypeTitle = _titleController.text;
    var fineTypeDefaultAmount = _defaultAmountController.text;
    var doesFineTypeAlreadyExistByTitle =
        widget.fineTypeDetailsList.any((x) => x.title == fineTypeTitle);

    if (fineTypeTitle.isEmpty || fineTypeDefaultAmount.isEmpty) {
      // Show CupertinoDialog if user title or default amount is empty
      showAdaptiveDialog(
        context: context,
        builder: (context) => AlertDialog.adaptive(
          title: Text(AppLocalizations.of(context)!.matchPollErrorTitle),
          content:
              Text(AppLocalizations.of(context)!.uiPleaseEnterATitleAndDefault),
          actions: <Widget>[
            AppDialogAction(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: Text('Ok'),
            ),
          ],
        ),
      );

      return false;
    }

    if (doesFineTypeAlreadyExistByTitle) {
      // Show CupertinoDialog if fine type already exists
      showAdaptiveDialog(
        context: context,
        builder: (context) => AlertDialog.adaptive(
          title: Text(AppLocalizations.of(context)!.matchPollErrorTitle),
          content: Text(
              AppLocalizations.of(context)!.uiTheFineTypeAlreadyExistsPlease),
          actions: <Widget>[
            AppDialogAction(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: Text('Ok'),
            ),
          ],
        ),
      );

      return false;
    }

    await FinesRepository.createFineType(
      fineTypeTitle,
      fineTypeDefaultAmount,
    );
    AppAnalytics.logEvent('fine_type_created');

    return true;
  }
}
