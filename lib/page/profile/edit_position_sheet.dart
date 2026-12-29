import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// Lets the signed-in player pick their position. Returns the chosen position
/// key, or null when dismissed.
Future<String?> showEditPositionSheet(
  BuildContext context, {
  required String? current,
}) {
  final colors = AppColors.of(context);
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: colors.background,
    showDragHandle: true,
    builder: (context) {
      final styles =
          Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
      final l10n = AppLocalizations.of(context)!;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.md,
            0,
            Spacing.md,
            Spacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.uiChoosePosition, style: styles.sectionHeader),
              const SizedBox(height: Spacing.md),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: [
                  for (final position in inFormPositions)
                    _PositionPill(
                      key: ValueKey('edit-position-$position'),
                      position: position,
                      selected: current == position,
                      onTap: () => Navigator.pop(context, position),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// A position; the chosen one has the colour of its line on the pitch.
class _PositionPill extends StatelessWidget {
  final String position;
  final bool selected;
  final VoidCallback onTap;

  const _PositionPill({
    super.key,
    required this.position,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final (fill, text) = selected
        ? colors.playerLine(PlayerLine.of(position))
        : (colors.surface, colors.dirt);
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: fill,
          foregroundColor: text,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: const StadiumBorder(),
          textStyle: styles.button.copyWith(fontSize: 16),
        ),
        child: Text(inFormPositionLabel(position)),
      ),
    );
  }
}
