import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The small dark button inside a card, such as "Påmind".
class DarkPillButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final double fontSize;
  final double minWidth;
  final bool showChevron;
  final bool loading;

  /// Read by screen readers in place of [text], e.g. with the player's name.
  final String? semanticLabel;

  const DarkPillButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.fontSize = 14,
    this.minWidth = 88,
    this.showChevron = false,
    this.loading = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.dirt,
        foregroundColor: colors.white,
        disabledBackgroundColor: colors.background,
        disabledForegroundColor: colors.textSecondary,
        minimumSize: Size(minWidth, 48),
        padding: EdgeInsets.fromLTRB(
          showChevron ? 18 : 14,
          8,
          14,
          8,
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        elevation: 0,
        shape: const StadiumBorder(),
        textStyle: styles.button.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
      child: loading
          ? const AppSpinner(radius: 9)
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    text,
                    semanticsLabel: semanticLabel,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (showChevron)
                  const KopaIcon(
                    KopaIcons.chevronRight,
                    size: 16,
                    strokeWidth: 2.6,
                  ),
              ],
            ),
    );
  }
}
