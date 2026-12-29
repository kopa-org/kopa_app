import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The title above a section, with an optional "Se mere" at the end.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onActionPressed;

  /// An arrow after the action, for one that opens another page.
  final bool showChevron;

  /// In place of the action, e.g. "8 tilmeldt".
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionText,
    this.onActionPressed,
    this.showChevron = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final trailing = this.trailing;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: styles.sectionHeader),
              ),
            ),
            if (trailing != null)
              trailing
            else if (actionText != null && onActionPressed != null)
              TextButton(
                onPressed: onActionPressed,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: colors.dirt,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Text(
                      actionText!,
                      style: styles.bodyBold.copyWith(
                        fontSize: 16,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w700,
                        color: colors.dirt,
                      ),
                    ),
                    if (showChevron)
                      const KopaIcon(KopaIcons.chevronRight, size: 16),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
