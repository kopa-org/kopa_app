import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// A row of filters where one is chosen, e.g. "Mål, Assists, I form". It
/// scrolls sideways and keeps the chosen one in view.
class FilterChips extends StatefulWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Space before the first and after the last, so the row can run to the
  /// screen's edges.
  final EdgeInsets padding;

  const FilterChips({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<FilterChips> createState() => _FilterChipsState();
}

class _FilterChipsState extends State<FilterChips> {
  final _selectedKey = GlobalKey();

  @override
  void didUpdateWidget(FilterChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == widget.selectedIndex) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _selectedKey.currentContext;
      if (!mounted || chip == null) return;
      // Only this row moves, never the page around it.
      Scrollable.of(chip).position.ensureVisible(
            chip.findRenderObject()!,
            alignment: .5,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: widget.padding,
      child: Row(
        spacing: Spacing.xs,
        children: [
          for (final (i, label) in widget.labels.indexed)
            MergeSemantics(
              key: i == widget.selectedIndex ? _selectedKey : null,
              child: Semantics(
                button: true,
                selected: i == widget.selectedIndex,
                child: Material(
                  color: i == widget.selectedIndex
                      ? colors.track
                      : AppColors.transparent,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => widget.onSelected(i),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            label,
                            style: styles.bodyBold.copyWith(
                              fontSize: 15,
                              height: 1.2,
                              letterSpacing: 0,
                              fontWeight: i == widget.selectedIndex
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: i == widget.selectedIndex
                                  ? colors.dirt
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
