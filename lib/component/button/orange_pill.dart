import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';

/// The soft orange button for something that waits for somebody to do it.
class OrangePill extends StatelessWidget {
  final String text;

  /// Read aloud in place of [text], for a button whose meaning depends on
  /// what is next to it.
  final String? semanticLabel;
  final VoidCallback onPressed;

  const OrangePill({
    super.key,
    required this.text,
    required this.onPressed,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: colors.tintOrange,
        foregroundColor: colors.dirt,
        minimumSize: const Size(48, 44),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const StadiumBorder(),
        textStyle: sizedText(context, 14, FontWeight.w600),
      ),
      child: Text(text, semanticsLabel: semanticLabel),
    );
  }
}
