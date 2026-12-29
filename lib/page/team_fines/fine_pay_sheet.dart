import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/button/mobile_pay_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/cubits/pending_mobile_payment_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/page/team_fines/fine_rows.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

/// Pays the signed-in player's fines: pick which, then MobilePay or cash.
///
/// Pops with true when the player should set the team's MobilePay link.
Future<bool?> showFinePaySheet(
  BuildContext context, {
  required int fineBoxId,
  required List<FineDetails> fines,
  required String userName,
  required String? mobilePayBoxId,
  required bool canSetLink,
  required PendingMobilePaymentCubit pendingPayment,
}) =>
    showCupertinoModalBottomSheet<bool>(
      context: context,
      expand: false,
      useRootNavigator: true,
      builder: (_) => FinePaySheet(
        fineBoxId: fineBoxId,
        fines: fines,
        userName: userName,
        mobilePayBoxId: mobilePayBoxId,
        canSetLink: canSetLink,
        pendingPayment: pendingPayment,
      ),
    );

class FinePaySheet extends StatefulWidget {
  final int fineBoxId;

  /// The player's unpaid fines.
  final List<FineDetails> fines;
  final String userName;
  final String? mobilePayBoxId;

  /// Fine managers can add a missing MobilePay link themselves.
  final bool canSetLink;
  final PendingMobilePaymentCubit pendingPayment;
  final Future<bool> Function(int fineBoxId, String amount, List<int> fineIds)
      payCash;

  const FinePaySheet({
    super.key,
    required this.fineBoxId,
    required this.fines,
    required this.userName,
    required this.mobilePayBoxId,
    required this.canSetLink,
    required this.pendingPayment,
    this.payCash = FinesRepository.depositAmountToFineBox,
  });

  @override
  State<FinePaySheet> createState() => _FinePaySheetState();
}

class _FinePaySheetState extends State<FinePaySheet> {
  /// Most people pay everything, so everything is picked from the start.
  late final _chosen = {for (final fine in widget.fines) fine.id};
  bool _savingCash = false;

  List<FineDetails> get _fines =>
      widget.fines.where((fine) => _chosen.contains(fine.id)).toList();

  int get _amount => _fines.fold(0, (sum, fine) => sum + fine.owedAmount);

  void _toggle(int id) => setState(() {
        if (!_chosen.remove(id)) _chosen.add(id);
      });

  Future<void> _payCash() async {
    final messenger = AppMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    final fines = _fines;
    setState(() => _savingCash = true);
    try {
      await widget.payCash(
        widget.fineBoxId,
        '$_amount',
        [for (final fine in fines) fine.id],
      );
      AppAnalytics.logEvent(
        'fine_deposit_completed',
        parameters: {'fine_count': fines.length},
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      messenger.show(l10n.mobilePayPaidSaveFailed, tone: AppMessageTone.error);
      if (mounted) setState(() => _savingCash = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final fines = _fines;
    final amount = _amount;
    final hasLink = widget.mobilePayBoxId?.trim().isNotEmpty ?? false;

    return Material(
      color: colors.background,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                      child:
                          Text(l10n.finePayTitle, style: styles.sectionHeader),
                    ),
                    Text(
                      unbroken(l10n.amountKroner(amount)),
                      style: styles.sectionHeader
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FineListCard(
                children: [
                  for (final fine in widget.fines)
                    _PayRow(
                      fine: fine,
                      chosen: _chosen.contains(fine.id),
                      onTap: _savingCash ? null : () => _toggle(fine.id),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (hasLink)
                MobilePayButton(
                  amount: amount,
                  message: l10n.uiFines(widget.userName),
                  mobilePayBoxId: widget.mobilePayBoxId,
                  buttonText: l10n.mobilePayAmount(amount),
                  outlined: false,
                  enabled: fines.isNotEmpty && !_savingCash,
                  width: double.infinity,
                  onBeforeOpen: () => widget.pendingPayment.start(
                    fineBoxId: widget.fineBoxId,
                    userFineIds: [for (final fine in fines) fine.id],
                    amount: amount,
                  ),
                  // Kopa asks "did you pay?" when the player is back.
                  onOpened: () {
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  onOpenFailed: widget.pendingPayment.cancel,
                )
              else ...[
                FineNotice(
                  text: widget.canSetLink
                      ? l10n.mobilePayBoxMissing
                      : l10n.mobilePayBoxOwnerRequired,
                ),
                if (widget.canSetLink) ...[
                  const SizedBox(height: 8),
                  Button(
                    buttonText: l10n.mobilePayBoxAdd,
                    width: double.infinity,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ],
              const SizedBox(height: 4),
              Button(
                key: const ValueKey('fine-pay-cash'),
                buttonText: l10n.fineBoxMarkCashPaid,
                variant: ButtonVariant.tertiary,
                width: double.infinity,
                enabled: fines.isNotEmpty,
                loading: _savingCash,
                onPressed: _payCash,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PayRow extends StatelessWidget {
  final FineDetails fine;
  final bool chosen;
  final VoidCallback? onTap;

  const _PayRow({
    required this.fine,
    required this.chosen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return MergeSemantics(
      child: Semantics(
        checked: chosen,
        child: InkWell(
          key: ValueKey('pay-fine-${fine.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: chosen ? colors.dirt : AppColors.transparent,
                    border: chosen
                        ? null
                        : Border.all(color: colors.switchOff, width: 2),
                  ),
                  child: chosen
                      ? KopaIcon(
                          KopaIcons.check,
                          size: 14,
                          strokeWidth: 3.5,
                          color: colors.white,
                        )
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fine.fineTypeDetails.title,
                        style: styles.bodyBold.copyWith(
                          fontSize: 16,
                          height: 1.25,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w600,
                          color: colors.dirt,
                        ),
                      ),
                      Text(
                        fineDay(l10n, fine.createdAt),
                        style: styles.body.copyWith(
                          fontSize: 14,
                          height: 1.4,
                          letterSpacing: 0,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  unbroken(l10n.amountKroner(fine.owedAmount)),
                  style: styles.bodyBold.copyWith(
                    fontSize: 16,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w700,
                    color: colors.dirt,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
