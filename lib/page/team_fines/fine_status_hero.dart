import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/fines/dark_pill_button.dart';
import 'package:kopa/component/fines/rise_in.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// What the player owes and the way to pay it, or that they owe nothing.
class FineStatusHero extends StatelessWidget {
  final List<FineDetails> unpaid;
  final VoidCallback onPay;

  const FineStatusHero({super.key, required this.unpaid, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final owes = unpaid.isNotEmpty;
    final amount = unbroken(
      l10n.amountKroner(unpaid.fold(0, (sum, f) => sum + f.owedAmount)),
    );

    final text = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          child: Text(
            owes ? l10n.fineOwe(amount) : l10n.fineBoxDebtFreeTitle,
            style: styles.h2.copyWith(
              fontSize: 36,
              height: 1.05,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.3,
              color: colors.dirt,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          switch (unpaid) {
            [] => l10n.fineBoxDebtFreeBody,
            [final fine] => '${fine.fineTypeDetails.title}, '
                '${fineDay(l10n, fine.createdAt)}',
            _ => l10n.fineUnpaidCount(unpaid.length),
          },
          style: styles.body.copyWith(
            fontSize: 14,
            height: 1.4,
            letterSpacing: 0,
            fontWeight: FontWeight.w500,
            color: colors.dirt,
          ),
        ),
        if (owes) ...[
          const SizedBox(height: 16),
          DarkPillButton(
            key: const ValueKey('fine-pay'),
            text: l10n.finePayWithMobilePay,
            semanticLabel: '${l10n.finePayWithMobilePay}, $amount',
            fontSize: 15,
            showChevron: true,
            onPressed: onPay,
          ),
        ],
      ],
    );

    return LayoutBuilder(builder: (context, constraints) {
      // The drawing gives way when the text needs the room.
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final showDrawing = scale <= 1.2;
      final height = constraints.maxWidth < 350 ? 96.0 : 112.0;

      return RiseIn(
        key: ValueKey(owes),
        child: Container(
          constraints: const BoxConstraints(minHeight: 164),
          padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
          decoration: BoxDecoration(
            color: owes ? colors.tintOrange : colors.lightGrass,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            spacing: 8,
            children: [
              Expanded(child: text),
              if (showDrawing)
                SvgPicture.asset(
                  owes
                      ? 'assets/illustrations/kopa_flag.svg'
                      : 'assets/illustrations/kopa_heart.svg',
                  height: height,
                  colorFilter: ColorFilter.mode(colors.dirt, BlendMode.srcIn),
                  excludeFromSemantics: true,
                ),
            ],
          ),
        ),
      );
    });
  }
}

/// How many fines the player has had, what is missing and what is paid.
class FineNumbers extends StatelessWidget {
  final List<FineDetails> fines;

  const FineNumbers({super.key, required this.fines});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    int sum(bool paid) => fines
        .where((fine) => fine.hasBeenPaid == paid)
        .fold(0, (sum, fine) => sum + fine.owedAmount);

    return Row(
      spacing: 8,
      children: [
        _Number('${fines.length}', l10n.fineBoxStatFines),
        _Number(l10n.amountKroner(sum(false)), l10n.fineUnpaid),
        _Number(l10n.amountKroner(sum(true)), l10n.fineBoxStatPaid),
      ],
    );
  }
}

class _Number extends StatelessWidget {
  final String value;
  final String label;

  const _Number(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Expanded(
      child: MergeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  style: styles.h3.copyWith(
                    fontSize: 26,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.9,
                    color: colors.dirt,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: styles.body.copyWith(
                    fontSize: 14,
                    height: 1.2,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w500,
                    color: colors.textSecondary,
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
