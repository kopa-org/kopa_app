import 'package:flutter/material.dart';
import 'package:kopa/component/fines/fine_box_summary.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/team_fines/fine_actions.dart';
import 'package:kopa/page/team_fines/fine_history_page.dart';
import 'package:kopa/page/team_fines/fine_rows.dart';
import 'package:kopa/page/team_fines/fine_status_hero.dart';

/// The fine box page from the player's own debt and down.
class FineBoxSections extends StatefulWidget {
  final FineBoxCubit cubit;
  final FineBoxState state;
  final FineBoxDetails fineBox;
  final UserDetails user;
  final void Function(List<FineDetails> unpaid) onPay;
  final VoidCallback onSpending;
  final VoidCallback onSeeOwn;
  final ValueChanged<UserDetails> onSeePlayer;
  final VoidCallback onSeeAll;

  const FineBoxSections({
    super.key,
    required this.cubit,
    required this.state,
    required this.fineBox,
    required this.user,
    required this.onPay,
    required this.onSpending,
    required this.onSeeOwn,
    required this.onSeePlayer,
    required this.onSeeAll,
  });

  /// Rows shown before "Se alle".
  static const maxRows = 5;

  @override
  State<FineBoxSections> createState() => _FineBoxSectionsState();
}

class _FineBoxSectionsState extends State<FineBoxSections> {
  bool _showAllDebts = false;

  static const _maxRows = FineBoxSections.maxRows;

  Widget _section(
    String title, {
    String? action,
    VoidCallback? onAction,
    required Widget child,
  }) =>
      Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: title,
              actionText: action,
              onActionPressed: onAction,
            ),
            const SizedBox(height: 2),
            child,
          ],
        ),
      );

  Widget _fineList(List<FineEntry> entries, {required bool canManage}) =>
      FineListCard(
        children: [
          for (final entry in entries.take(_maxRows))
            FineRow(
              entry: entry,
              currentUserId: widget.user.id,
              onTap: () => openFine(
                context,
                widget.cubit,
                entry,
                canManage: canManage,
              ),
              saving: widget.state.savingFineIds.contains(entry.fine.id),
              onMarkPaid: canManage && !entry.fine.hasBeenPaid
                  ? () => confirmMarkPaid(context, widget.cubit, [entry])
                  : null,
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = widget.user;
    final fineBox = widget.fineBox;
    final canManage = user.canManageFines;

    final entries = fineBox.entries;
    final own = entries.where((entry) => entry.user.id == user.id).toList();
    final others = entries.where((entry) => entry.user.id != user.id).toList();
    final ownFines = [for (final entry in own) entry.fine];
    final unpaid = ownFines.where((fine) => !fine.hasBeenPaid).toList();
    final debts =
        fineBox.debts.where((debt) => debt.user.id != user.id).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FineStatusHero(unpaid: unpaid, onPay: () => widget.onPay(unpaid)),
        const SizedBox(height: 8),
        FineNumbers(fines: ownFines),
        _section(
          l10n.fineTeamBox,
          child: FineBoxSummary(
            fineBox: fineBox,
            large: true,
            onTap: fineBox.withdrawals.isEmpty ? null : widget.onSpending,
          ),
        ),
        if (canManage) ...[
          if (others.isNotEmpty)
            _section(
              l10n.fineOthersOwing,
              action: debts.length <= _maxRows
                  ? null
                  : _showAllDebts
                      ? l10n.fineShowFewer
                      : l10n.fineBoxSeeAll,
              onAction: () => setState(() => _showAllDebts = !_showAllDebts),
              child: debts.isEmpty
                  ? FineNotice(text: l10n.fineOthersPaid, good: true)
                  : _debtList(debts),
            ),
          _section(
            l10n.fineRecent,
            action: entries.isEmpty ? null : l10n.fineBoxSeeAll,
            onAction: widget.onSeeAll,
            child: entries.isEmpty
                ? FineNotice(text: l10n.fineBoxRecentEmpty)
                : _fineList(entries, canManage: true),
          ),
        ] else ...[
          if (own.isNotEmpty)
            _section(
              l10n.fineYours,
              action: own.length > _maxRows ? l10n.fineBoxSeeAll : null,
              onAction: widget.onSeeOwn,
              child: Column(
                spacing: 8,
                children: [
                  for (final entry in own.take(_maxRows))
                    OwnFineCard(
                      fine: entry.fine,
                      onTap: () => openFine(
                        context,
                        widget.cubit,
                        entry,
                        canManage: false,
                      ),
                    ),
                ],
              ),
            ),
          _section(
            l10n.fineOthers,
            action: others.isEmpty ? null : l10n.fineBoxSeeAll,
            onAction: widget.onSeeAll,
            child: others.isEmpty
                ? FineNotice(text: l10n.fineBoxRecentEmpty)
                : _fineList(others, canManage: false),
          ),
        ],
      ],
    );
  }

  Widget _debtList(List<PlayerDebt> debts) {
    final now = DateTime.now();
    return FineListCard(
      children: [
        for (final debt in _showAllDebts ? debts : debts.take(_maxRows))
          DebtRow(
            debt: debt,
            reminded: widget.state.wasReminded(debt, now),
            sending: widget.state.remindingUserIds.contains(debt.user.id),
            onRemind: () => remindPlayer(context, widget.cubit, debt),
            onTap: () => widget.onSeePlayer(debt.user),
          ),
      ],
    );
  }
}
