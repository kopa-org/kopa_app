import 'package:flutter/material.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The team's fine box: what is in it, what is still owed, and both added
/// up. The same for every role, on Home and in the fine box.
class FineBoxSummary extends StatelessWidget {
  final FineBoxDetails fineBox;
  final VoidCallback? onTap;

  /// The bigger numbers of the fine box page itself.
  final bool large;

  const FineBoxSummary({
    super.key,
    required this.fineBox,
    this.onTap,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final inBox = fineBox.currentAmount;
    final owed = fineBox.totalOwedAmount;

    Widget amount(
      double value,
      String label, {
      double? size,
      CrossAxisAlignment align = CrossAxisAlignment.start,
    }) {
      size ??= large ? 32 : 28;
      return MergeSemantics(
        child: Column(
          crossAxisAlignment: align,
          mainAxisSize: MainAxisSize.min,
          spacing: 3,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                l10n.amountKroner(value.round()),
                maxLines: 1,
                style: styles.h2.copyWith(
                  fontSize: size,
                  height: 1.1,
                  letterSpacing: -.03 * size,
                  fontWeight: FontWeight.w800,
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
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget bar(double value, Color color) => Expanded(
          flex: value.round().clamp(1, 1 << 30),
          child: Container(
            height: large ? 14 : 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(large ? 5 : 4),
            ),
          ),
        );

    return KopaCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: amount(inBox, l10n.fineBoxInBox),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: amount(
                    owed,
                    l10n.fineBoxOutstanding,
                    align: CrossAxisAlignment.end,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 4,
            children: [
              if (inBox > 0) bar(inBox, colors.grass),
              if (owed > 0) bar(owed, colors.sunset),
              if (inBox <= 0 && owed <= 0) bar(1, colors.track),
            ],
          ),
          const SizedBox(height: 14),
          amount(inBox + owed, l10n.fineBoxWhenAllPaid, size: large ? 20 : 18),
        ],
      ),
    );
  }
}
