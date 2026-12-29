import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "+ Tilføj ..." across the bottom of a card.
class AddButton extends StatelessWidget {
  final String label;

  /// Null while it cannot be used, e.g. while saving.
  final VoidCallback? onPressed;

  const AddButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.background,
        foregroundColor: colors.dirt,
        disabledBackgroundColor: colors.background,
        disabledForegroundColor: colors.textSecondary,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        elevation: 0,
        shape: const StadiumBorder(),
        textStyle: styles.button.copyWith(fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          const KopaIcon(KopaIcons.plus, size: 18, strokeWidth: 2.4),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
