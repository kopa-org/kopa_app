import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A big number with a label on a soft colour, e.g. "3 Mål".
///
/// Two sizes: the small one for a row of three or four, the large one for a
/// page of its own numbers, with room for a [hint] such as "Nr. 2 på holdet".
class TintTile extends StatelessWidget {
  final Color color;
  final String? value;

  /// Shown in place of [value], e.g. small yellow and red cards.
  final Widget? child;
  final String label;
  final String? hint;
  final bool large;

  /// Height of the number; by default 36, or 52 for a [large] tile.
  final double? valueSize;
  final VoidCallback? onTap;

  const TintTile({
    super.key,
    required this.color,
    required this.label,
    this.value,
    this.child,
    this.hint,
    this.large = false,
    this.valueSize,
    this.onTap,
  }) : assert((value == null) != (child == null), 'Give a value or a child');

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final size = valueSize ?? (large ? 52.0 : 36.0);
    final hint = this.hint;

    return MergeSemantics(
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(large ? 20 : 14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: large
                ? const EdgeInsets.fromLTRB(16, 16, 12, 14)
                : const EdgeInsets.fromLTRB(10, 12, 10, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: size,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: child ??
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            value!,
                            maxLines: 1,
                            style: styles.h2.copyWith(
                              fontSize: size,
                              fontWeight: FontWeight.w800,
                              height: 1,
                              letterSpacing: -.033 * size,
                              color: colors.dirt,
                            ),
                          ),
                        ),
                  ),
                ),
                SizedBox(height: large ? 10 : 6),
                Text(
                  label,
                  // Large text gets a second line where there is room for it.
                  maxLines: large ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.bodyBold.copyWith(
                    fontSize: large ? 16 : 14,
                    fontWeight: large ? FontWeight.w700 : FontWeight.w600,
                    height: 1.2,
                    letterSpacing: 0,
                    color: colors.dirt,
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    hint,
                    style: styles.body.copyWith(
                      fontSize: 14,
                      height: 1.3,
                      letterSpacing: 0,
                      color: colors.dirt,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small yellow or red card.
class BookingCard extends StatelessWidget {
  final bool red;
  final double height;

  const BookingCard({super.key, required this.red, this.height = 28});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: height * 20 / 28,
      height: height,
      decoration: BoxDecoration(
        color: red ? colors.cardRed : colors.cardYellow,
        borderRadius: BorderRadius.circular(height / 7),
      ),
    );
  }
}
