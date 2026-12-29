import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/fines/dark_pill_button.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Rows on one white card, as wide as the page.
class FineListCard extends StatelessWidget {
  final List<Widget> children;

  const FineListCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) => KopaCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        clip: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}

/// One fine: who, what for, when, how much and whether it is paid.
class FineRow extends StatelessWidget {
  final FineEntry entry;
  final int? currentUserId;
  final VoidCallback onTap;

  /// Marks it as paid. Only for fine managers, and only while it is unpaid.
  final VoidCallback? onMarkPaid;
  final bool saving;

  const FineRow({
    super.key,
    required this.entry,
    required this.currentUserId,
    required this.onTap,
    this.onMarkPaid,
    this.saving = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final FineEntry(:user, :fine) = entry;
    final onMarkPaid = this.onMarkPaid;
    final amount = l10n.amountKroner(fine.owedAmount);

    final what = _RowText(
      title: fine.fineTypeDetails.title,
      subtitle: '${fineName(l10n, user, currentUserId)} · '
          '${fineDay(l10n, fine.createdAt)}',
    );

    final amountAndMore = onMarkPaid == null
        ? _AmountAndStatus(fine: fine)
        : _MarkPaid(
            key: ValueKey('mark-paid-fine-${fine.id}'),
            amount: amount,
            semanticLabel: '${l10n.fineMarkPaidShort}, '
                '${fine.fineTypeDetails.title}, '
                '${fineName(l10n, user, currentUserId)}, $amount',
            saving: saving,
            onTap: onMarkPaid,
          );
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Semantics(
      container: true,
      child: InkWell(
        key: ValueKey('fine-row-${fine.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ConstrainedBox(
            constraints:
                BoxConstraints(minHeight: onMarkPaid == null ? 68 : 76),
            child: Row(
              spacing: 12,
              children: [
                ExcludeSemantics(
                  child: PlayerCircle.forName(
                    user.name,
                    position: user.position,
                    size: 40,
                  ),
                ),
                if (largeText)
                  // Side by side they would squeeze the title away.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        what,
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: amountAndMore,
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  )
                else ...[
                  Expanded(child: what),
                  amountAndMore,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowText extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _RowText({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final subtitle = this.subtitle;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: styles.bodyBold.copyWith(
              fontSize: 16,
              height: 1.25,
              letterSpacing: 0,
              fontWeight: FontWeight.w600,
              color: colors.dirt,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle,
              style: styles.body.copyWith(
                fontSize: 14,
                height: 1.4,
                letterSpacing: 0,
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

/// "25 kr." over "Mangler" or "Betalt".
class _AmountAndStatus extends StatelessWidget {
  final FineDetails fine;
  final double size;

  const _AmountAndStatus({required this.fine, this.size = 16});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          unbroken(l10n.amountKroner(fine.owedAmount)),
          style: styles.bodyBold.copyWith(
            fontSize: size,
            height: 1.25,
            letterSpacing: size > 16 ? -.4 : 0,
            fontWeight: size > 16 ? FontWeight.w800 : FontWeight.w700,
            color: colors.dirt,
          ),
        ),
        Text(
          fine.hasBeenPaid ? l10n.fineBoxStatPaid : l10n.fineUnpaid,
          style: styles.bodyBold.copyWith(
            fontSize: 14,
            height: 1.4,
            letterSpacing: 0,
            fontWeight: FontWeight.w600,
            color: fine.hasBeenPaid
                ? colors.successForeground
                : colors.errorForeground,
          ),
        ),
      ],
    );
  }
}

/// The amount and "Marker betalt". The whole corner reacts, not just the
/// small pill.
class _MarkPaid extends StatelessWidget {
  final String amount;
  final String semanticLabel;
  final bool saving;
  final VoidCallback onTap;

  const _MarkPaid({
    super.key,
    required this.amount,
    required this.semanticLabel,
    required this.saving,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final onTap = saving ? null : this.onTap;

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60, minWidth: 60),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 3,
            children: [
              Text(
                unbroken(amount),
                style: styles.bodyBold.copyWith(
                  fontSize: 16,
                  height: 1.25,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w700,
                  color: colors.dirt,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: ShapeDecoration(
                  color: saving ? colors.background : colors.dirt,
                  shape: const StadiumBorder(),
                ),
                child: saving
                    ? const AppSpinner(radius: 8)
                    : Text(
                        l10n.fineMarkPaidShort,
                        style: styles.bodyBold.copyWith(
                          fontSize: 14,
                          height: 1.2,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w700,
                          color: colors.white,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the player's own fines, with its date in front.
class OwnFineCard extends StatelessWidget {
  final FineDetails fine;
  final VoidCallback onTap;

  const OwnFineCard({super.key, required this.fine, required this.onTap});

  @override
  Widget build(BuildContext context) => KopaCard(
        key: ValueKey('fine-row-${fine.id}'),
        padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
        onTap: onTap,
        child: Row(
          spacing: 12,
          children: [
            FineDateBadge(date: fine.createdAt),
            Expanded(child: _RowText(title: fine.fineTypeDetails.title)),
            _AmountAndStatus(fine: fine, size: 18),
          ],
        ),
      );
}

class FineDateBadge extends StatelessWidget {
  final DateTime date;

  const FineDateBadge({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      constraints: const BoxConstraints(minWidth: 52, minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 1,
        children: [
          Text(
            '${date.toLocal().day}',
            style: styles.bodyBold.copyWith(
              fontSize: 18,
              height: 1.1,
              letterSpacing: 0,
              fontWeight: FontWeight.w800,
              color: colors.dirt,
            ),
          ),
          Text(
            fineMonth(l10n, date),
            style: styles.body.copyWith(
              fontSize: 14,
              height: 1.1,
              letterSpacing: 0,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// A player who owes money, with "Påmind".
class DebtRow extends StatelessWidget {
  final PlayerDebt debt;
  final VoidCallback onTap;
  final VoidCallback onRemind;

  /// A reminder went out less than a day ago.
  final bool reminded;
  final bool sending;

  const DebtRow({
    super.key,
    required this.debt,
    required this.onTap,
    required this.onRemind,
    required this.reminded,
    required this.sending,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final name = fineName(l10n, debt.user, null);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final amount = Text(
      unbroken(l10n.amountKroner(debt.amount)),
      style: styles.bodyBold.copyWith(
        fontSize: 18,
        height: 1.25,
        letterSpacing: -.4,
        fontWeight: FontWeight.w800,
        color: colors.dirt,
      ),
    );
    final button = DarkPillButton(
      key: ValueKey('remind-${debt.user.id}'),
      text: reminded ? l10n.fineReminded : l10n.fineRemind,
      semanticLabel: reminded
          ? '${l10n.fineReminded}, $name'
          : l10n.fineRemindPlayer(name),
      loading: sending,
      onPressed: reminded ? null : onRemind,
    );

    return Semantics(
      container: true,
      child: InkWell(
        key: ValueKey('debt-${debt.user.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Row(
              spacing: 12,
              children: [
                ExcludeSemantics(
                  child: PlayerCircle.forName(
                    debt.user.name,
                    position: debt.user.position,
                    size: 40,
                  ),
                ),
                Expanded(
                  child: _RowText(
                    title: name,
                    subtitle: l10n.fineBoxPlayerFineCount(debt.fines.length),
                  ),
                ),
                if (largeText)
                  // Side by side they would squeeze the name away.
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: 4,
                      children: [amount, button],
                    ),
                  )
                else ...[
                  amount,
                  button,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A line of text where a list would be.
class FineNotice extends StatelessWidget {
  final String text;

  /// Mint, for good news.
  final bool good;

  const FineNotice({super.key, required this.text, this.good = false});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return KopaCard(
      color: good ? colors.lightGrass : colors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: SizedBox(
        width: double.infinity,
        child: Text(
          text,
          style: styles.bodyBold.copyWith(
            fontSize: 16,
            height: 1.3,
            letterSpacing: 0,
            fontWeight: good ? FontWeight.w700 : FontWeight.w500,
            color: good ? colors.dirt : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
