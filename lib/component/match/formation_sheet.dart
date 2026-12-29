import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/football_pitch.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/l10n/current_l10n.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Lets the user choose a formation; null when dismissed.
Future<String?> showFormationSheet(
  BuildContext context, {
  required String current,
  required int playerCount,
}) =>
    showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.transparent,
      isScrollControlled: true,
      builder: (_) => _FormationSheet(
        currentFormation: current,
        formations: playerCount == 11
            ? const ['4-3-3', '4-4-2', '3-5-2', '4-2-3-1']
            : const ['2-3-1', '3-2-1', '2-2-2', '3-1-2'],
      ),
    );

class _FormationSheet extends StatelessWidget {
  final String currentFormation;
  final List<String> formations;

  const _FormationSheet({
    required this.currentFormation,
    required this.formations,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.82;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        math.max(32, mediaQuery.padding.bottom + 16),
      ),
      decoration: BoxDecoration(
        color: colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.of(context).textSecondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(AppLocalizations.of(context)!.uiChooseFormation,
              style: styles.h5.copyWith(fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.uiChooseTheFormationThatSuitsYour,
            style: styles.caption1.copyWith(color: colors.grey7),
          ),
          const SizedBox(height: 20),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final formation in formations) ...[
                    _FormationOption(
                      formation: formation,
                      selected: formation == currentFormation,
                      colors: colors,
                      styles: styles,
                      onTap: () => Navigator.of(context).pop(formation),
                    ),
                    if (formation != formations.last)
                      const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormationOption extends StatelessWidget {
  final String formation;
  final bool selected;
  final AppColors colors;
  final AppTextStyles styles;
  final VoidCallback onTap;

  const _FormationOption({
    required this.formation,
    required this.selected,
    required this.colors,
    required this.styles,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? colors.background : colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? colors.primary : colors.divider),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              height: 40,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border.all(color: colors.divider),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const WhitePitch(borderRadius: 6, lineWidth: 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.uiFormation(formation),
                    style: styles.body4.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formationDescription(formation),
                    style: styles.caption1.copyWith(color: colors.grey7),
                  ),
                ],
              ),
            ),
            if (selected)
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(CupertinoIcons.check_mark,
                    color: colors.white, size: 13),
              ),
          ],
        ),
      ),
    );
  }
}

String _formationDescription(String formation) {
  return switch (formation) {
    '2-3-1' => currentL10n.uiStandard7ASide,
    '3-2-1' => currentL10n.uiDefensiveBalance,
    '2-2-2' => currentL10n.uiSymmetricControl,
    '3-1-2' => currentL10n.uiAttackingWidth,
    '4-3-3' => currentL10n.uiAttackingWidth,
    '4-4-2' => currentL10n.uiClassicBalance,
    '3-5-2' => currentL10n.uiMidfieldControl,
    '4-2-3-1' => currentL10n.uiControlledPressing,
    _ => currentL10n.uiCustomLineup,
  };
}
