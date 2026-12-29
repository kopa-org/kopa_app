import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// What a fine manager can do behind "…".
enum FineBoxMenuAction { link, types, admins, deposit, withdraw, spending }

class FineBoxMenuItem {
  final FineBoxMenuAction action;
  final KopaIcons icon;
  final String title;
  final String subtitle;

  const FineBoxMenuItem({
    required this.action,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

/// Opens the "Administration" menu under the button at [anchor] and returns
/// what was picked, or null.
Future<FineBoxMenuAction?> showFineBoxMenu(
  BuildContext context, {
  required Rect anchor,
  required List<FineBoxMenuItem> items,
}) {
  final l10n = AppLocalizations.of(context)!;
  final reduceMotion = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<FineBoxMenuAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: l10n.fineDetailClose,
    barrierColor: AppColors.of(context).dirt.withValues(alpha: .18),
    transitionDuration:
        reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
    pageBuilder: (context, _, __) => _Menu(anchor: anchor, items: items),
    transitionBuilder: (context, animation, _, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      final size = MediaQuery.sizeOf(context);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: .6, end: 1.0).animate(curved),
          alignment: Alignment(
            anchor.center.dx / size.width * 2 - 1,
            anchor.bottom / size.height * 2 - 1,
          ),
          child: child,
        ),
      );
    },
  );
}

class _Menu extends StatelessWidget {
  final Rect anchor;
  final List<FineBoxMenuItem> items;

  const _Menu({required this.anchor, required this.items});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final media = MediaQuery.of(context);
    final top = anchor.bottom + 8;
    final largeText = media.textScaler.scale(1) > 1.3;

    return Stack(
      children: [
        Positioned(
          top: top,
          right: 16,
          child: Container(
            width: math.min(largeText ? 340 : 272, media.size.width - 32),
            constraints: BoxConstraints(
              maxHeight:
                  media.size.height - top - math.max(media.padding.bottom, 16),
            ),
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
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.fineAdministration,
                          style: styles.bodyBold.copyWith(
                            fontSize: 14,
                            height: 1.2,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w700,
                            color: colors.dirt,
                          ),
                        ),
                      ),
                    ),
                    for (final item in items) _MenuRow(item: item),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final FineBoxMenuItem item;

  const _MenuRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: ValueKey('fine-menu-${item.action.name}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).pop(item.action),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                spacing: 12,
                children: [
                  KopaIcon(item.icon, size: 22, color: colors.dirt),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          item.title,
                          style: styles.bodyBold.copyWith(
                            fontSize: 16,
                            height: 1.25,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w600,
                            color: colors.dirt,
                          ),
                        ),
                        Text(
                          item.subtitle,
                          style: styles.body.copyWith(
                            fontSize: 14,
                            height: 1.3,
                            letterSpacing: 0,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
