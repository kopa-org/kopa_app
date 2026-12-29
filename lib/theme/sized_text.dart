import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The app's font at a size and weight given by the design, for places where
/// the text is the graphic: countdowns, scores and big numbers.
TextStyle sizedText(
  BuildContext context,
  double size,
  FontWeight weight, {
  double height = 1.2,
  double spacing = 0,
  Color? color,
}) {
  final styles =
      Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
  return styles.bodyBold.copyWith(
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    color: color ?? AppColors.of(context).dirt,
  );
}
