import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// Title block at the top of a main tab (match schedule, statistics, squad).
///
/// Place it inside the screen's 16 px gutter; it adds the extra 4 px inset
/// so the title lines up with the text inside the cards below it.
class TabPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Optional control under the title, such as the season selector.
  final Widget? bottom;

  /// Optional button at the end of the title row, e.g. iOS's "+".
  final Widget? trailing;

  const TabPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.bottom,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final subtitle = this.subtitle;
    final bottom = this.bottom;
    final trailing = this.trailing;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final heading = Semantics(
      header: true,
      // A one-word title would break in the middle when the text is large.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          maxLines: 1,
          style: styles.pageTitle.copyWith(color: colors.dirt),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (stacked) ...[
            heading,
            if (trailing != null) ...[const SizedBox(height: 10), trailing],
          ] else
            Row(
              children: [
                Expanded(child: heading),
                if (trailing != null) trailing,
              ],
            ),
          if (subtitle != null) ...[
            const SizedBox(height: Spacing.xs),
            Text(
              subtitle,
              style: styles.body3.copyWith(color: colors.textSecondary),
            ),
          ],
          if (bottom != null) ...[
            const SizedBox(height: 10),
            bottom,
          ],
        ],
      ),
    );
  }
}
