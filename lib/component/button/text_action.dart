import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A green text button: a small action next to a title or a bigger button.
class TextAction extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool destructive;
  final EdgeInsetsGeometry padding;

  const TextAction({
    super.key,
    required this.text,
    required this.onPressed,
    this.destructive = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor:
            destructive ? colors.errorForeground : colors.successForeground,
        minimumSize: const Size(48, 48),
        padding: padding,
        shape: const StadiumBorder(),
        textStyle: styles.button,
      ),
      child: Text(text, textAlign: TextAlign.center),
    );
  }
}
