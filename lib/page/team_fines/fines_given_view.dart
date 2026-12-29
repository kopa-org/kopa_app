import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/fines/fine_close_page.dart';
import 'package:kopa/component/fines/rise_in.dart';
import 'package:kopa/cubits/give_fines_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/page/team_fines/fine_rows.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "3 bøder er givet", what they were, and the way to take them back.
class FinesGivenView extends StatelessWidget {
  final GiveFinesState state;
  final VoidCallback onUndo;
  final VoidCallback onDone;

  const FinesGivenView({
    super.key,
    required this.state,
    required this.onUndo,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final undo = FinePageButton(
      key: const ValueKey('give-fines-undo'),
      text: l10n.fineUndo,
      secondary: true,
      loading: state.saving,
      onPressed: onUndo,
    );
    final done = FinePageButton(
      key: const ValueKey('give-fines-done'),
      text: l10n.fineDone,
      onPressed: state.saving ? null : onDone,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RiseIn(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          Text(
                            l10n.fineGivenTitle(state.givenCount),
                            style: styles.h2.copyWith(
                              fontSize: 44,
                              height: 1.05,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.6,
                              color: colors.dirt,
                            ),
                          ),
                          Text(
                            l10n.fineGivenBody(
                              l10n.amountKroner(state.givenTotal),
                            ),
                            style: styles.body.copyWith(
                              fontSize: 16,
                              height: 1.45,
                              letterSpacing: 0,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FineListCard(
                  children: [
                    for (final fines in state.given)
                      RiseIn(child: _GivenRow(fines: fines)),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            safeBottom > 16 ? safeBottom : 16,
          ),
          child: largeText
              ? Column(spacing: 8, children: [done, undo])
              : Row(
                  spacing: 8,
                  children: [
                    Expanded(flex: 100, child: undo),
                    Expanded(flex: 145, child: done),
                  ],
                ),
        ),
      ],
    );
  }
}

class _GivenRow extends StatelessWidget {
  final GivenFines fines;

  const _GivenRow({required this.fines});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final style = styles.bodyBold.copyWith(
      fontSize: 16,
      height: 1.25,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
      color: colors.dirt,
    );

    return Semantics(
      container: true,
      label: '${fines.type.title}, '
          '${fines.players.map((user) => user.name).join(', ')}, '
          '${l10n.amountKroner(fines.amount)}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              Expanded(child: Text(fines.type.title, style: style)),
              PlayerStack(
                players: [
                  for (final user in fines.players)
                    (name: user.name, position: user.position),
                ],
                max: 3,
                size: 28,
                overlap: 2,
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 64),
                child: Text(
                  unbroken(l10n.amountKroner(fines.amount)),
                  textAlign: TextAlign.end,
                  style: style.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
