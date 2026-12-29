import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/theme/app_colors.dart';

/// The round 48 px button for back, close and more at the top of a page.
class RoundIconButton extends StatelessWidget {
  final KopaIcons icon;

  /// Read by screen readers and shown as the tooltip.
  final String label;
  final VoidCallback? onPressed;

  /// Defaults to the card colour. On a coloured header, pass a see-through
  /// white.
  final Color? background;
  final double size;

  const RoundIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.background,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // The label is on the icon and not on the tooltip: screen readers treat a
    // tooltip as extra help, not as the button's name.
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: IconButton(
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: background ?? colors.surface,
          foregroundColor: colors.dirt,
          fixedSize: Size.square(size),
          minimumSize: Size.square(size),
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
        ),
        icon: Semantics(label: label, child: KopaIcon(icon, size: 22)),
      ),
    );
  }
}
