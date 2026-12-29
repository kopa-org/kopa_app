import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/chip/filter_chips.dart';
import 'package:kopa/component/home/home_statistics.dart';
import 'package:kopa/component/home/home_statistics_bars.dart';
import 'package:kopa/component/card/tint_tile.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';
import 'package:kopa/theme/spacing.dart';

/// The player's own season as cards to swipe through. The filters above and
/// the cards follow each other.
class HomeStatisticsDeck extends StatefulWidget {
  final HomeStatistics statistics;
  final VoidCallback onOpenStatistics;
  final VoidCallback onOpenInForm;

  const HomeStatisticsDeck({
    super.key,
    required this.statistics,
    required this.onOpenStatistics,
    required this.onOpenInForm,
  });

  @override
  State<HomeStatisticsDeck> createState() => _HomeStatisticsDeckState();
}

class _HomeStatisticsDeckState extends State<HomeStatisticsDeck> {
  static const _gap = 8.0;

  PageController? _pages;
  double _step = 0;
  int _index = 0;

  /// The card a tapped filter is on its way to, so the ones passed do not
  /// light up.
  int? _goingTo;

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || !metrics.hasContentDimensions) return false;
    if (_goingTo == null) {
      // The last cards share the end of the deck, where the last one counts.
      final last = _cardCount - 1;
      final index = metrics.pixels >= metrics.maxScrollExtent - 6
          ? last
          : (metrics.pixels / _step).round().clamp(0, last);
      if (index != _index) setState(() => _index = index);
    }
    return false;
  }

  Future<void> _goTo(int index) async {
    final position = _pages?.position;
    if (position == null) return;
    setState(() {
      _index = index;
      _goingTo = index;
    });
    final target = math.min(index * _step, position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(target);
    } else {
      await position.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
    if (mounted && _goingTo == index) _goingTo = null;
  }

  int get _cardCount => widget.statistics.form == null ? 5 : 7;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cards = _cards(context, l10n);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    if (_index >= cards.length) _index = cards.length - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        FilterChips(
          labels: [for (final card in cards) card.label],
          selectedIndex: _index,
          onSelected: _goTo,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
        ),
        SizedBox(
          height: 200 * scale,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final viewport = constraints.maxWidth - Spacing.md;
              final width = math.min(304 * scale, viewport - 2 * Spacing.lg);
              final step = width + _gap;
              if (_pages == null || step != _step) {
                _step = step;
                final old = _pages;
                _pages = PageController(
                  viewportFraction: step / viewport,
                  initialPage: _index,
                );
                if (old != null) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => old.dispose());
                }
              }
              return Padding(
                padding: const EdgeInsets.only(left: Spacing.md),
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: Listener(
                    // A finger takes over from a tapped filter.
                    onPointerDown: (_) => _goingTo = null,
                    child: PageView(
                      key: const ValueKey('home-statistics-deck'),
                      controller: _pages,
                      padEnds: false,
                      clipBehavior: Clip.none,
                      children: [
                        for (final (i, card) in cards.indexed)
                          Padding(
                            padding: const EdgeInsets.only(right: _gap),
                            child: AnimatedOpacity(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 300),
                              opacity: i == _index ? 1 : .5,
                              child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.3,
                                child: card,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  List<_StatCard> _cards(BuildContext context, AppLocalizations l10n) {
    final stats = widget.statistics;
    final colors = AppColors.of(context);
    final form = stats.form;
    final formRank = stats.formRank;
    final votes = stats.votes ?? 0;
    final awards = stats.playerOfTheMatch ?? 0;

    return [
      _StatCard(
        label: l10n.homeStatGoals,
        color: colors.tintBlue,
        value: '${stats.goals}',
        unit: l10n.homeUnitGoals(stats.goals),
        detail: stats.goalsRank?.label(l10n),
        onTap: widget.onOpenStatistics,
        art: const [
          _Drawing('kopa_stat_goal',
              right: -24, bottom: -6, height: 160, flip: true),
        ],
      ),
      _StatCard(
        label: l10n.homeStatAssists,
        color: colors.tintGreen,
        value: '${stats.assists}',
        unit: l10n.homeUnitAssists(stats.assists),
        detail: stats.assistsRank?.label(l10n),
        onTap: widget.onOpenStatistics,
        art: const [
          _Drawing('kopa_walk', left: 66, bottom: -4, height: 92),
          _Drawing('kopa_walk', right: -16, bottom: 2, height: 128, flip: true),
          _Drawing('kopa_stat_ball', left: 146, bottom: 16, height: 36),
        ],
      ),
      if (form != null) ...[
        _StatCard(
          label: l10n.homeStatForm,
          color: colors.surface,
          value: localNumber(l10n, form),
          unit: l10n.uiPointsLabel,
          title: l10n.homeFormSeason,
          onTap: widget.onOpenInForm,
          footer: stats.formByMatch.isEmpty
              ? null
              : HomeFormBars(points: stats.formByMatch),
        ),
        _StatCard(
          label: l10n.homeStatRank,
          color: colors.tintOrange,
          value: formRank == null ? '-' : l10n.homeRankNumber(formRank.rank),
          unit: l10n.homeRankUnit,
          detail: l10n.homeFormSeason,
          onTap: widget.onOpenInForm,
          art: const [
            _Drawing('kopa_stat_podium', right: 18, bottom: 18, height: 80),
          ],
        ),
      ],
      _StatCard(
        label: l10n.homeStatMatches,
        color: colors.surface,
        value: '${stats.matches}',
        unit: l10n.homeUnitMatches(stats.matches),
        detail: switch (stats.teamMatches) {
          final total? => l10n.homeMatchesOfTeam(total),
          null => null,
        },
        onTap: widget.onOpenStatistics,
        footer:
            stats.played.isEmpty ? null : HomePlayedDots(played: stats.played),
      ),
      _StatCard(
        label: l10n.homeStatVotes,
        color: colors.tintPurple,
        value: '$votes',
        unit: l10n.homeUnitVotes(votes),
        detail: awards > 0 ? l10n.homePlayerOfTheMatchTimes(awards) : null,
        onTap: widget.onOpenStatistics,
        art: const [
          _Drawing('kopa_stat_votes', right: 4, bottom: -8, height: 118),
        ],
      ),
      _cardsCard(l10n, colors, stats.yellowCards, stats.redCards),
    ];
  }

  _StatCard _cardsCard(
    AppLocalizations l10n,
    AppColors colors,
    int yellow,
    int red,
  ) {
    final total = yellow + red;
    final (unit, detail) = switch ((yellow, red)) {
      (0, 0) => (l10n.homeUnitCards(0), l10n.homeNoCards),
      (> 0, 0) => (l10n.homeUnitYellowCards(yellow), l10n.homeNoRedCards),
      (0, > 0) => (l10n.homeUnitRedCards(red), l10n.homeNoYellowCards),
      _ => (l10n.homeUnitCards(total), l10n.homeCardsSplit(yellow, red)),
    };
    // Three fit in the corner; a red one is always among them.
    final reds = math.min(red, yellow == 0 ? 3 : math.max(1, 3 - yellow));
    final fan = [
      for (var i = 0; i < math.min(yellow, 3 - reds); i++) false,
      for (var i = 0; i < reds; i++) true,
    ];
    const angles = {
      1: [.175],
      2: [-.1, .175],
      3: [-.244, -.017, .209],
    };

    return _StatCard(
      label: l10n.homeStatCards,
      color: colors.tintRed,
      value: '$total',
      unit: unit,
      detail: detail,
      onTap: widget.onOpenStatistics,
      art: [
        for (final (i, isRed) in fan.indexed)
          Positioned(
            right: 30 + 38.0 * (fan.length - 1 - i),
            bottom: 24,
            child: Transform.rotate(
              angle: angles[fan.length]![i],
              child: Container(
                decoration: BoxDecoration(
                  color: colors.tintRed,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(3),
                child: BookingCard(red: isRed, height: 84),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  /// The filter above that leads to this card.
  final String label;
  final Color color;
  final String value;
  final String unit;

  /// Above the number, which is then smaller to leave room for [footer].
  final String? title;
  final String? detail;
  final Widget? footer;
  final List<Widget> art;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.color,
    required this.value,
    required this.unit,
    required this.onTap,
    this.title,
    this.detail,
    this.footer,
    this.art = const [],
  });

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final detail = this.detail;
    final footer = this.footer;
    final size = title == null ? 72.0 : 44.0;

    return MergeSemantics(
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusLargeIncreased),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              ...art,
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null) ...[
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sizedText(context, 14, FontWeight.w600),
                        ),
                        const SizedBox(height: 5),
                      ],
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          spacing: 7,
                          children: [
                            Text(
                              value,
                              style: sizedText(context, size, FontWeight.w800,
                                  height: 1, spacing: -.036 * size),
                            ),
                            Text(
                              unit,
                              style: sizedText(context, title == null ? 20 : 16,
                                  FontWeight.w700,
                                  spacing: title == null ? -.4 : 0),
                            ),
                          ],
                        ),
                      ),
                      if (detail != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sizedText(context, 14, FontWeight.w500,
                              height: 1.3),
                        ),
                      ],
                      if (footer != null) ...[
                        const SizedBox(height: 8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: footer,
                          ),
                        ),
                      ],
                    ],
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

class _Drawing extends StatelessWidget {
  final String name;
  final double? left;
  final double? right;
  final double bottom;
  final double height;
  final bool flip;

  const _Drawing(
    this.name, {
    this.left,
    this.right,
    required this.bottom,
    required this.height,
    this.flip = false,
  });

  @override
  Widget build(BuildContext context) => Positioned(
        left: left,
        right: right,
        bottom: bottom,
        child: Transform.flip(
          flipX: flip,
          child: SvgPicture.asset(
            'assets/illustrations/$name.svg',
            height: height,
            excludeFromSemantics: true,
          ),
        ),
      );
}
