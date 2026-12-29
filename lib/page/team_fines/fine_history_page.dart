import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/page/team_fines/fine_actions.dart';
import 'package:kopa/page/team_fines/fine_box_view.dart';
import 'package:kopa/page/team_fines/fine_detail_sheet.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/page/team_fines/fine_rows.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Opens a fine and carries out what a fine manager picks there.
Future<void> openFine(
  BuildContext context,
  FineBoxCubit cubit,
  FineEntry entry, {
  required bool canManage,
}) async {
  final action = await showFineDetails(context, entry, canManage: canManage);
  if (action == null || !context.mounted) return;
  switch (action) {
    case FineDetailAction.markPaid:
      await confirmMarkPaid(context, cubit, [entry]);
    case FineDetailAction.delete:
      await confirmDeleteFine(context, cubit, entry);
  }
}

/// "Se alle": every fine this season, newest first, or one player's.
class FineHistoryPage extends StatelessWidget {
  /// The fine box page's own, so both show the same.
  final FineBoxCubit cubit;
  final String title;

  /// Only this player's fines.
  final int? userId;
  final bool canManage;
  final int? currentUserId;

  /// Leaves the signed-in player's own fines out, as in "Andres bøder".
  final bool othersOnly;

  const FineHistoryPage({
    super.key,
    required this.cubit,
    required this.title,
    required this.canManage,
    this.userId,
    this.currentUserId,
    this.othersOnly = false,
  });

  bool _shows(FineEntry entry) =>
      (userId == null || entry.user.id == userId) &&
      (!othersOnly || entry.user.id != currentUserId);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PageScaffold(
      title: title,
      showBackButton: true,
      backgroundColor: AppColors.of(context).background,
      useBottomSafeArea: false,
      body: FineBoxView(
        cubit: cubit,
        builder: (context, state, fineBox) {
          final entries = fineBox.entries.where(_shows).toList();
          final unpaid =
              entries.where((entry) => !entry.fine.hasBeenPaid).toList();
          // "Mark all" is only for one player at a time.
          final canMarkAll = canManage && userId != null && unpaid.length > 1;
          final saving = unpaid
              .any((entry) => state.savingFineIds.contains(entry.fine.id));

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + mainTabBottomContentPadding(context),
            ),
            children: [
              if (canMarkAll) ...[
                Button(
                  key: const ValueKey('mark-all-fines-paid'),
                  buttonText: l10n.fineBoxMarkAllPaid(l10n.amountKroner(
                    unpaid.fold(0, (sum, e) => sum + e.fine.owedAmount),
                  )),
                  loading: saving,
                  width: double.infinity,
                  onPressed: () => confirmMarkPaid(context, cubit, unpaid),
                ),
                const SizedBox(height: 16),
              ],
              if (entries.isEmpty)
                FineNotice(text: l10n.fineBoxRecentEmpty)
              else
                FineListCard(
                  children: [
                    for (final entry in entries)
                      FineRow(
                        entry: entry,
                        currentUserId: currentUserId,
                        onTap: () => openFine(
                          context,
                          cubit,
                          entry,
                          canManage: canManage,
                        ),
                        saving: state.savingFineIds.contains(entry.fine.id),
                        onMarkPaid: canManage && !entry.fine.hasBeenPaid
                            ? () => confirmMarkPaid(context, cubit, [entry])
                            : null,
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

/// What has been taken out of the box, newest first.
class FineSpendingPage extends StatelessWidget {
  final FineBoxCubit cubit;

  const FineSpendingPage({super.key, required this.cubit});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PageScaffold(
      title: l10n.fineSpendingTitle,
      showBackButton: true,
      backgroundColor: AppColors.of(context).background,
      useBottomSafeArea: false,
      body: FineBoxView(
        cubit: cubit,
        builder: (context, _, fineBox) => ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            24 + mainTabBottomContentPadding(context),
          ),
          children: [
            if (fineBox.withdrawals.isEmpty)
              FineNotice(text: l10n.fineSpendingEmpty)
            else
              FineListCard(
                children: [
                  for (final withdrawal in fineBox.withdrawals)
                    _WithdrawalRow(withdrawal: withdrawal),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _WithdrawalRow extends StatelessWidget {
  final FineBoxWithdrawal withdrawal;

  const _WithdrawalRow({required this.withdrawal});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final note = withdrawal.note?.trim() ?? '';

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.isEmpty ? l10n.fineBoxWithdrawalNoNote : note,
                    style: styles.bodyBold.copyWith(
                      fontSize: 16,
                      height: 1.25,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w600,
                      color: colors.dirt,
                    ),
                  ),
                  Text(
                    '${withdrawal.userName ?? l10n.fineBoxWithdrawalUnknownUser}'
                    ' · ${fineDay(l10n, withdrawal.createdAt)}',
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
              unbroken('-${l10n.amountKroner(withdrawal.amount.round())}'),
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
    );
  }
}
