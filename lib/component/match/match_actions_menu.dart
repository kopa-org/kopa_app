import 'package:flutter/material.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

typedef _MenuAction = ({
  String key,
  KopaIcons icon,
  String label,
  VoidCallback onSelected,
  bool isDestructive,
});

/// The "more" button of a match's or training's page. Its choices open in a
/// card right below it; one without a callback is left out.
class MatchActionsMenu extends StatelessWidget {
  final bool isTraining;
  final bool hasFinalScore;

  /// Trainings only.
  final VoidCallback? onEdit;
  final VoidCallback? onEditLineup;

  /// Shows or hides the line-up, or the picked team, named by
  /// [visibilityLabel].
  final VoidCallback? onToggleVisibility;
  final String? visibilityLabel;
  final VoidCallback? onResult;
  final VoidCallback onDelete;

  const MatchActionsMenu({
    super.key,
    required this.isTraining,
    this.hasFinalScore = false,
    this.onEdit,
    this.onEditLineup,
    this.onToggleVisibility,
    this.visibilityLabel,
    this.onResult,
    required this.onDelete,
  });

  List<_MenuAction> _actions(AppLocalizations l10n) => [
        if (onEdit case final onEdit?)
          (
            key: 'edit-training-action',
            icon: KopaIcons.edit,
            label: l10n.eventEditTraining,
            onSelected: onEdit,
            isDestructive: false,
          ),
        if (onEditLineup case final onEditLineup?)
          (
            key: 'match-edit-lineup-action',
            icon: KopaIcons.shirt,
            label: l10n.matchMenuEditLineup,
            onSelected: onEditLineup,
            isDestructive: false,
          ),
        if (onToggleVisibility case final onToggle?)
          (
            key: 'match-visibility-action',
            icon: KopaIcons.eye,
            label: visibilityLabel ?? l10n.matchMenuShowLineup,
            onSelected: onToggle,
            isDestructive: false,
          ),
        if (onResult case final onResult?)
          (
            key: 'match-register-result-action',
            icon: KopaIcons.scoreboard,
            label: hasFinalScore
                ? l10n.matchActionsEditResult
                : l10n.matchFabEnterResult,
            onSelected: onResult,
            isDestructive: false,
          ),
        (
          key: 'delete-match-action',
          icon: KopaIcons.trash,
          label: isTraining ? l10n.eventDeleteTraining : l10n.matchDelete,
          onSelected: onDelete,
          isDestructive: true,
        ),
      ];

  Future<void> _open(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final box = context.findRenderObject()! as RenderBox;
    final button = box.localToGlobal(Offset.zero) & box.size;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final selected = await showGeneralDialog<_MenuAction>(
      context: context,
      barrierDismissible: true,
      barrierLabel: l10n.matchMenuClose,
      barrierColor: AppColors.of(context).dirt.withValues(alpha: .18),
      transitionDuration: Duration(milliseconds: reduceMotion ? 0 : 180),
      pageBuilder: (context, _, __) => _MenuCard(
        actions: _actions(l10n),
        button: button,
      ),
      transitionBuilder: (_, animation, __, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: .94, end: 1.0).animate(curved),
            alignment: Alignment.topRight,
            child: child,
          ),
        );
      },
    );
    selected?.onSelected();
  }

  @override
  Widget build(BuildContext context) => RoundIconButton(
        key: const ValueKey('match-actions-menu'),
        icon: KopaIcons.more,
        label: AppLocalizations.of(context)!.matchActionsMore,
        background: AppColors.of(context).surface.withValues(alpha: .42),
        onPressed: () => _open(context),
      );
}

class _MenuCard extends StatelessWidget {
  final List<_MenuAction> actions;

  /// Where the button is on the screen.
  final Rect button;

  const _MenuCard({required this.actions, required this.button});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final screen = MediaQuery.sizeOf(context);
    final top = button.bottom + 8;
    // Wider when the text is larger, but never wider than the screen.
    final width = (MediaQuery.textScalerOf(context).scale(16) / 16 * 232)
        .clamp(232.0, screen.width - 32);

    return Stack(
      children: [
        Positioned(
          top: top,
          right: 16,
          width: width,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screen.height - top - 24),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: colors.floatingShadow,
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Material(
                color: colors.surface,
                borderRadius: BorderRadius.circular(22),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      for (final action in actions)
                        InkWell(
                          key: ValueKey(action.key),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.of(context).pop(action),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                spacing: 12,
                                children: [
                                  KopaIcon(
                                    action.icon,
                                    size: 22,
                                    color: action.isDestructive
                                        ? colors.errorForeground
                                        : colors.dirt,
                                  ),
                                  Expanded(
                                    child: Text(
                                      action.label,
                                      style: styles.bodyBold.copyWith(
                                        fontSize: 16,
                                        height: 1.2,
                                        letterSpacing: 0,
                                        fontWeight: FontWeight.w600,
                                        color: action.isDestructive
                                            ? colors.errorForeground
                                            : colors.dirt,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
