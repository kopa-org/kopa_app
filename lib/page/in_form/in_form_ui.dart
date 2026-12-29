import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/l10n/current_l10n.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

class InFormPanel extends StatelessWidget {
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Border? border;

  const InFormPanel({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(Spacing.md),
    this.onTap,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return SizedBox(
      width: double.infinity,
      child: Material(
        color: color ?? colors.surface,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusLarge),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Spacing.borderRadiusLarge),
          child: Ink(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Spacing.borderRadiusLarge),
              border: border,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class InFormEyebrow extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? textColor;

  const InFormEyebrow({
    super.key,
    required this.label,
    this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color ?? colors.lightGrass,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: styles.caption.copyWith(
          color: textColor ?? colors.dirt,
          fontWeight: FontWeight.w700,
          letterSpacing: .2,
        ),
      ),
    );
  }
}

class InFormAvatar extends StatelessWidget {
  final String name;
  final double radius;

  const InFormAvatar({
    super.key,
    required this.name,
    this.radius = 22,
  });

  @override
  Widget build(BuildContext context) =>
      AppAvatar(initials: initialsFor(name), radius: radius);
}

class InFormMascot extends StatelessWidget {
  final String asset;
  final double size;
  final Color? color;

  const InFormMascot({
    super.key,
    required this.asset,
    required this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return RepaintBoundary(
      child: SvgPicture.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        colorFilter: ColorFilter.mode(color ?? colors.grass, BlendMode.srcIn),
      ),
    );
  }
}

class InFormMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const InFormMetric({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(Spacing.borderRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: colors.dirt),
            const SizedBox(height: Spacing.sm),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.sectionHeader.copyWith(
                color: colors.dirt,
                height: 1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.caption.copyWith(color: colors.dirt),
            ),
          ],
        ),
      ),
    );
  }
}

class InFormPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? selectedColor;
  final IconData? icon;

  const InFormPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final background =
        selected ? selectedColor ?? colors.grass : colors.surface;
    final foreground = selected ? AppColors.of(context).white : colors.dirt;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: styles.caption.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of several to choose from, such as a position.
class InFormChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const InFormChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final background = selected ? colors.grass : colors.surface;
    final foreground = selected ? AppColors.of(context).white : colors.dirt;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        // 44 high to look at, 48 to tap.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Ink(
            decoration: ShapeDecoration(
              color: background,
              shape: const StadiumBorder(),
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: styles.body3.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class InFormSectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const InFormSectionTitle({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: styles.sectionHeader.copyWith(
              color: colors.dirt,
              height: 1.05,
              letterSpacing: -.4,
            ),
          ),
        ),
        if (action != null)
          onAction == null
              ? Text(
                  action!,
                  style: styles.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : TextButton(
                  onPressed: onAction,
                  child: Text(action!),
                ),
      ],
    );
  }
}

String initialsFor(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

/// A point value in the app's language, without a trailing ",0" for whole
/// numbers: "104,5", "−3".
String inFormNumber(double value) {
  final number =
      NumberFormat('0.#', currentL10n.localeName).format(value.abs());
  return value < 0 && number != '0' ? '−$number' : number;
}

/// Like [inFormNumber], with an explicit "+" for positive values.
String inFormSigned(double value) {
  final prefix = value > 0 ? '+' : '';
  return '$prefix${inFormNumber(value)}';
}

/// The tint behind a point category's heading.
Color inFormCategoryColor(AppColors colors, String category) =>
    switch (category) {
      'offensive' => colors.tintBlue,
      'defensive' => colors.tintGreen,
      'team_result' => colors.tintOrange,
      'discipline' => colors.tintRed,
      'participation' => colors.tintYellow,
      _ => colors.lightSky65,
    };

/// Points on a green or red pill, such as "+18,5".
class InFormPointsPill extends StatelessWidget {
  final double value;

  const InFormPointsPill(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 58),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: ShapeDecoration(
        color: value < 0 ? colors.tintRed : colors.tintGreen,
        shape: const StadiumBorder(),
      ),
      child: Text(
        inFormSigned(value),
        textAlign: TextAlign.center,
        style: context.text(
          16,
          weight: FontWeight.w700,
          height: 1.1,
          color: value < 0 ? colors.errorForeground : colors.successForeground,
        ),
      ),
    );
  }
}

/// One line of points: what it was for, and "+3" in green or "−1" in red.
class InFormScoreLine extends StatelessWidget {
  final String label;
  final String? caption;
  final double value;

  const InFormScoreLine({
    super.key,
    required this.label,
    required this.value,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = this.caption;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 38),
        child: Row(
          spacing: Spacing.itemGap,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text(16)),
                    if (caption != null)
                      Text(
                        caption,
                        style: context.text(14, color: colors.textSecondary),
                      ),
                  ],
                ),
              ),
            ),
            Text(
              inFormSigned(value),
              style: context.text(
                16,
                weight: FontWeight.w700,
                color: value < 0
                    ? colors.errorForeground
                    : colors.successForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A category's name on its own colour, across the width of the card.
class InFormCategoryHeading extends StatelessWidget {
  final String category;
  final bool large;

  const InFormCategoryHeading(this.category, {super.key, this.large = false});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: inFormCategoryColor(AppColors.of(context), category),
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: large ? 12 : 7,
        ),
        child: Semantics(
          header: true,
          child: Text(
            inFormCategoryLabel(category),
            style: large
                ? context.text(18,
                    weight: FontWeight.w700, height: 1.2, spacing: -.4)
                : context.text(14, weight: FontWeight.w700, height: 1.2),
          ),
        ),
      );
}
