import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/utils/crash_reporting.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/button/mobile_pay_button.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';

class DepositModal extends StatefulWidget {
  final int fineBoxId;
  final String? mobilePayBoxId;

  /// What the team still owes, ready to show, such as "25 kr".
  final String outstanding;

  const DepositModal({
    super.key,
    required this.fineBoxId,
    required this.mobilePayBoxId,
    required this.outstanding,
  });

  @override
  State<DepositModal> createState() => _DepositModalState();
}

class _DepositModalState extends State<DepositModal> {
  late TextEditingController _depositController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _depositController = TextEditingController();
    _depositController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _depositController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        theme.extension<AppTextStyles>() ?? AppTextStyles.light;

    return PageScaffold(
      title: AppLocalizations.of(context)!.fineBoxDeposit,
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
          onPressed: _isSaving ? null : _save,
          child: Text(
            AppLocalizations.of(context)!.matchTasksSave,
            style: appTextStyles.bodyBold.copyWith(color: appColors.primary),
          ),
        ),
      ],
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
                margin: const EdgeInsets.all(20.0),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: appColors.surface,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                        color: appColors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Column(
                      children: [
                        Text(widget.outstanding,
                            style: appTextStyles.sectionHeader),
                        const SizedBox(height: 5),
                        Text(
                          AppLocalizations.of(context)!.uiStillToBePaid,
                          style: appTextStyles.caption
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    )
                  ],
                )),
            Container(
              margin: const EdgeInsets.fromLTRB(20, 5, 20, 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: appColors.surface,
                borderRadius: BorderRadius.circular(12.0),
                boxShadow: [
                  BoxShadow(
                      color: appColors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: Column(
                children: [
                  Text(AppLocalizations.of(context)!.uiAmountToDeposit,
                      style: appTextStyles.bodyBold),
                  const SizedBox(height: 16),
                  CupertinoTextField(
                    placeholder: AppLocalizations.of(context)!.uiEG100,
                    controller: _depositController,
                    keyboardType: TextInputType.number,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                ],
              ),
            ),
            Container(
                margin: const EdgeInsets.fromLTRB(20, 5, 20, 20),
                padding: const EdgeInsets.only(top: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Column(
                      children: [
                        MobilePayButton(
                          amount: int.tryParse(_depositController.text),
                          message: AppLocalizations.of(context)!.fineBoxTitle,
                          mobilePayBoxId: widget.mobilePayBoxId,
                        ),
                      ],
                    )
                  ],
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final amount = await depositAmountToFineBox();
      if (amount != null && mounted) Navigator.pop(context, amount);
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context)
            .show(AppLocalizations.of(context)!.fineBoxDepositFailed);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<String?> depositAmountToFineBox() async {
    var depositedAmount = _depositController.text;
    if (depositedAmount.isEmpty || depositedAmount == '0') {
      showAdaptiveDialog(
        context: context,
        builder: (context) => AlertDialog.adaptive(
          title: Text(AppLocalizations.of(context)!.matchPollErrorTitle),
          content: Text(
              AppLocalizations.of(context)!.uiPleaseEnterAnAmountGreaterThan),
          actions: <Widget>[
            AppDialogAction(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Ok'),
            ),
          ],
        ),
      );
      return null;
    }
    await FinesRepository.depositAmountToFineBox(
        widget.fineBoxId, depositedAmount, []);
    AppAnalytics.logEvent('fine_deposit_completed');
    return depositedAmount;
  }
}
