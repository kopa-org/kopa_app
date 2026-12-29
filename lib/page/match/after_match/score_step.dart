import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/page/match/after_match/after_match_parts.dart';
import 'package:kopa/page/match/after_match/entrance.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

typedef ScoreSide = ({String name, int goals, TeamLogoDesign? logo});

/// "Hvordan gik det?": the two scores, counted up and down.
class ScoreStep extends StatelessWidget {
  final ScoreSide home;
  final ScoreSide away;
  final String subtitle;
  final bool busy;
  final String? error;
  final void Function({required bool home, required int by}) onChange;
  final VoidCallback onSave;

  const ScoreStep({
    super.key,
    required this.home,
    required this.away,
    required this.subtitle,
    required this.busy,
    this.error,
    required this.onChange,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StepLayout(
      error: error,
      actions: [
        TallAction(
          child: Button(
            key: const ValueKey('after-match-save-score'),
            buttonText: l10n.afterMatchSaveScore('${home.goals}–${away.goals}'),
            width: double.infinity,
            loading: busy,
            onPressed: onSave,
          ),
        ),
      ],
      children: [
        StepHeading(title: l10n.afterMatchScoreTitle, subtitle: subtitle),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Expanded(
                child: _ScoreCard(
                  id: 'home',
                  side: home,
                  enabled: !busy,
                  onChange: (by) => onChange(home: true, by: by),
                ),
              ),
              Expanded(
                child: _ScoreCard(
                  id: 'away',
                  side: away,
                  enabled: !busy,
                  onChange: (by) => onChange(home: false, by: by),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final String id;
  final ScoreSide side;
  final bool enabled;
  final ValueChanged<int> onChange;

  const _ScoreCard({
    required this.id,
    required this.side,
    required this.enabled,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    Widget button(KopaIcons icon, String label, int by, Color background) =>
        Flexible(
          child: SizedBox(
            width: 64,
            height: 56,
            child: IconButton(
              key: ValueKey('after-match-$id-${by > 0 ? 'plus' : 'minus'}'),
              tooltip: label,
              onPressed: enabled
                  ? () {
                      HapticFeedback.selectionClick();
                      onChange(by);
                    }
                  : null,
              style: IconButton.styleFrom(
                backgroundColor: background,
                disabledBackgroundColor: background,
                foregroundColor: colors.dirt,
                padding: EdgeInsets.zero,
                shape: const StadiumBorder(),
              ),
              icon: KopaIcon(icon, size: 24),
            ),
          ),
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
        child: Column(
          children: [
            ExcludeSemantics(
              child: TeamAvatar(
                teamName: side.name,
                teamId: stableTeamSeed(side.name),
                logoDesign: side.logo,
                radius: 26,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              side.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: styles.bodyBold.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 12),
            // Takes up a one-line name next to a two-line one, so the
            // numbers stay level.
            const Spacer(),
            Semantics(
              liveRegion: true,
              label: '${side.name}: ${side.goals}',
              excludeSemantics: true,
              child: _RollingNumber(side.goals),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                button(KopaIcons.minus, l10n.afterMatchFewerGoals(side.name),
                    -1, colors.background),
                button(KopaIcons.plus, l10n.afterMatchMoreGoals(side.name), 1,
                    colors.lightGrass),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The big number; rolls up when it grows and down when it shrinks.
class _RollingNumber extends StatefulWidget {
  final int value;

  const _RollingNumber(this.value);

  @override
  State<_RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<_RollingNumber> {
  double _from = 0;

  @override
  void didUpdateWidget(_RollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _from = widget.value > oldWidget.value ? 39 : -39;
    }
  }

  @override
  Widget build(BuildContext context) => Entrance(
        key: ValueKey(widget.value),
        offset: Offset(0, _from),
        duration: Duration(milliseconds: _from == 0 ? 1 : 280),
        child: BigScore('${widget.value}'),
      );
}

/// 112 px figures. They do not grow with the text size: they are already the
/// largest thing on the screen, and shrink to fit instead of being cut.
class BigScore extends StatelessWidget {
  final String text;

  const BigScore(this.text, {super.key});

  /// "3–2", with air around the dash.
  BigScore.result(int home, int away, {super.key}) : text = '$home–$away';

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final dash = text.indexOf('–');
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          text: dash < 0 ? text : null,
          children: [
            if (dash > 0) ...[
              TextSpan(text: text.substring(0, dash - 1)),
              TextSpan(
                text: text.substring(dash - 1, dash + 1),
                style: const TextStyle(letterSpacing: 4),
              ),
              TextSpan(text: text.substring(dash + 1)),
            ],
          ],
        ),
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: styles.h2.copyWith(fontWeight: FontWeight.w800).copyWith(
          fontSize: 112,
          height: 1,
          letterSpacing: -4,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
