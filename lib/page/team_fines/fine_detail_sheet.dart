import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/page/team_fines/fine_rows.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

/// What a fine manager picked in the sheet.
enum FineDetailAction { markPaid, delete }

/// Shows when and where a fine was given, and any note written with it. Fine
/// managers can also mark it as paid or delete it; pass [canManage].
Future<FineDetailAction?> showFineDetails(
  BuildContext context,
  FineEntry entry, {
  bool canManage = false,
}) =>
    showCupertinoModalBottomSheet<FineDetailAction>(
      context: context,
      expand: false,
      useRootNavigator: true,
      builder: (_) => _FineDetailSheet(entry: entry, canManage: canManage),
    );

class _FineDetailSheet extends StatelessWidget {
  final FineEntry entry;
  final bool canManage;

  const _FineDetailSheet({required this.entry, required this.canManage});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final FineEntry(:user, :fine) = entry;
    final match = fine.match;
    final note = fine.note?.trim();
    // A paid fine is already counted in the box.
    final canChange = canManage && !fine.hasBeenPaid;

    return Material(
      color: colors.background,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            key: ValueKey('fine-detail-${fine.id}'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '${fine.fineTypeDetails.title}, '
                  '${l10n.amountKroner(fine.owedAmount)}',
                  style: styles.sectionHeader,
                ),
              ),
              const SizedBox(height: 14),
              FineListCard(
                children: [
                  _Line(
                    icon: KopaIcons.squad,
                    label: l10n.fineDetailPlayer,
                    value: user.name,
                  ),
                  _Line(
                    icon: KopaIcons.calendar,
                    label: l10n.fineDetailGiven,
                    value: DateHelper.getFormattedLongDate(
                      fine.createdAt.toLocal(),
                    ),
                  ),
                  if (match != null)
                    _Line(
                      icon: KopaIcons.matches,
                      label: l10n.fineDetailMatch,
                      value: [
                        if (match.opponent?.isNotEmpty == true)
                          l10n.fineMatchAgainst(match.opponent!),
                        DateHelper.getFormattedLongDate(match.date),
                      ].join(' · '),
                    ),
                  _Line(
                    icon: KopaIcons.coin,
                    label: l10n.fineDetailStatus,
                    value: fine.hasBeenPaid
                        ? l10n.fineBoxStatPaid
                        : l10n.fineDetailUnpaid,
                  ),
                  if (note != null && note.isNotEmpty)
                    _Line(
                      icon: KopaIcons.edit,
                      label: l10n.fineDetailNote,
                      value: note,
                    ),
                ],
              ),
              if (canChange) ...[
                const SizedBox(height: 16),
                Button(
                  key: const ValueKey('fine-detail-mark-paid'),
                  buttonText: l10n.fineBoxMarkPaid,
                  width: double.infinity,
                  onPressed: () =>
                      Navigator.of(context).pop(FineDetailAction.markPaid),
                ),
                const SizedBox(height: 8),
                Button(
                  key: ValueKey('delete-fine-${fine.id}'),
                  buttonText: l10n.fineBoxDeleteFine,
                  variant: ButtonVariant.destructive,
                  width: double.infinity,
                  onPressed: () =>
                      Navigator.of(context).pop(FineDetailAction.delete),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final KopaIcons icon;
  final String label;
  final String value;

  const _Line({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            KopaIcon(icon, size: 20, color: colors.textSecondary),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: styles.body.copyWith(
                      fontSize: 14,
                      height: 1.2,
                      letterSpacing: 0,
                      color: colors.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    style: styles.bodyBold.copyWith(
                      fontSize: 16,
                      height: 1.3,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w600,
                      color: colors.dirt,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
