import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/match/match_details_pinned_scroll_view.dart';
import 'package:kopa/component/match/match_face_off.dart';
import 'package:kopa/component/match/match_facts.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The frame of a match's or training's own page: a coloured header with the
/// date, the two teams and the facts, and the page's sections below.
///
/// Scrolling shrinks the header to the two badges with the kick-off time
/// between them.
class MatchPageScaffold extends StatelessWidget {
  final MatchDetails match;
  final TeamDetails? ownTeam;

  /// Between the badges; "VS" when null.
  final Widget? center;

  /// Between the small badges; the kick-off time when null.
  final Widget? collapsedCenter;

  /// Meeting time, kick-off and place.
  final bool showFacts;
  final VoidCallback? onOpenMap;

  /// In the top right corner, 48 px.
  final Widget? headerAction;
  final Future<void> Function() onRefresh;

  /// The page's sections, 40 px apart.
  final List<Widget> children;
  final Widget? bottomNavigationBar;
  final ScrollController? controller;

  const MatchPageScaffold({
    super.key,
    required this.match,
    this.ownTeam,
    this.center,
    this.collapsedCenter,
    this.showFacts = true,
    this.onOpenMap,
    this.headerAction,
    required this.onRefresh,
    required this.children,
    this.bottomNavigationBar,
    this.controller,
  });

  static const double sectionGap = 40;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.transparent,
      ),
      child: Scaffold(
        backgroundColor: colors.background,
        // The page scrolls behind the floating bar.
        extendBody: true,
        bottomNavigationBar: bottomNavigationBar,
        body: Builder(builder: (context) {
          final metrics =
              _HeaderMetrics.of(context, match, showFacts: showFacts);
          return MatchDetailsPinnedScrollView(
            controller: controller,
            onRefresh: onRefresh,
            expandedHeaderExtent: metrics.expanded,
            collapsedHeaderExtent: metrics.collapsed,
            backdropColor:
                match.isTraining ? colors.trainingSurface : colors.matchSurface,
            header: (_, collapse) => _MatchPageHeader(
              page: this,
              metrics: metrics,
              collapse: collapse,
            ),
            body: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                14,
                16,
                MediaQuery.paddingOf(context).bottom + 36,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: sectionGap,
                children: children,
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Text in the header grows to this at most: its rows are laid out side by
/// side and shrink away while scrolling.
const _maxHeaderTextScale = 1.3;

/// Where the parts of the header sit. Only the text heights vary.
class _HeaderMetrics {
  final double top;
  final double namesHeight;
  final double factsTop;
  final double expanded;

  const _HeaderMetrics._({
    required this.top,
    required this.namesHeight,
    required this.factsTop,
    required this.expanded,
  });

  static const double badge = 64;
  static const double smallBadge = 40;
  static const double nameWidth = 128;

  double get badgeCenter => top + 96;
  double get collapsed => top + 60;
  double get buttonCenter => top + 24;

  static TextStyle nameStyle(BuildContext context) =>
      (Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light)
          .bodyBold
          .copyWith(
            fontSize: 16,
            height: 1.2,
            letterSpacing: -.3,
            fontWeight: FontWeight.w800,
            color: AppColors.of(context).dirt,
          );

  static TextStyle categoryStyle(BuildContext context) =>
      nameStyle(context).copyWith(fontWeight: FontWeight.w600);

  factory _HeaderMetrics.of(
    BuildContext context,
    MatchDetails match, {
    required bool showFacts,
  }) {
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _maxHeaderTextScale);
    final top = MediaQuery.paddingOf(context).top + 5;

    double textHeight(String text, TextStyle style, double width) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final category = match.category?.trim() ?? '';
    final namesHeight = match.isTraining
        ? (category.isEmpty
            ? 0.0
            : textHeight(
                category,
                categoryStyle(context),
                MediaQuery.sizeOf(context).width - 48,
              ))
        : [
            for (final name in [match.homeTeam, match.awayTeam])
              textHeight(name ?? '?', nameStyle(context), nameWidth),
          ].reduce(math.max);

    // A line of facts: label, value and the place's padding.
    final factsHeight = scaler.scale(14) * 1.2 + scaler.scale(24) * 1.05 + 26;
    final namesBottom = top + 136 + namesHeight;
    final factsTop = namesBottom + 16;
    return _HeaderMetrics._(
      top: top,
      namesHeight: namesHeight,
      factsTop: factsTop,
      expanded: (showFacts ? factsTop + factsHeight : namesBottom) + 16,
    );
  }
}

class _MatchPageHeader extends StatelessWidget {
  final MatchPageScaffold page;
  final _HeaderMetrics metrics;

  /// 0 at the top of the page, 1 when fully shrunk.
  final double collapse;

  const _MatchPageHeader({
    required this.page,
    required this.metrics,
    required this.collapse,
  });

  /// 1 at the top of the page, gone after [share] of the way.
  double _gone(double share) => (1 - collapse / share).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final match = page.match;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxHeaderTextScale,
      child: ClipRect(
        child: ColoredBox(
          key: const ValueKey('match-page-header'),
          color:
              match.isTraining ? colors.trainingSurface : colors.matchSurface,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              clipBehavior: Clip.none,
              children: [
                if (match.isTraining)
                  ..._training(context, l10n)
                else
                  ..._teams(context, constraints.maxWidth),
                if (page.showFacts)
                  Positioned(
                    left: 24,
                    right: 16,
                    top: metrics.factsTop - 98 * collapse,
                    child: _Fading(
                      opacity: _gone(.4),
                      child: MatchFacts(
                        match: match,
                        isSpread: true,
                        onOpenMap: page.onOpenMap,
                      ),
                    ),
                  ),
                Positioned(
                  left: 72,
                  right: 72,
                  top: metrics.top,
                  height: 48,
                  child: Center(
                    child: _Fading(
                      opacity: _gone(1 / 3.5),
                      child: Semantics(
                        header: true,
                        child: Text(
                          DateHelper.getFormattedMatchDate(match.date),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _HeaderMetrics.nameStyle(context).copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: metrics.top,
                  child: RoundIconButton(
                    icon: KopaIcons.chevronLeft,
                    label: l10n.uiBack,
                    background: colors.surface.withValues(alpha: .42),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
                if (page.headerAction case final action?)
                  Positioned(right: 16, top: metrics.top, child: action),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _teams(BuildContext context, double width) {
    final match = page.match;
    final ownTeam = page.ownTeam;
    final ownIsHome = match.isOwnTeamHome(ownTeam?.title);
    final centerY =
        lerpDouble(metrics.badgeCenter, metrics.buttonCenter, collapse)!;
    // 63 px from the middle leaves room for the time between them.
    final centerX = lerpDouble(68, width / 2 - 63, collapse)!;

    Widget side({required bool isHome}) {
      final name = (isHome ? match.homeTeam : match.awayTeam) ?? '?';
      final x = isHome ? centerX : width - centerX;
      return Positioned(
        left: x - _HeaderMetrics.badge / 2,
        top: centerY - _HeaderMetrics.badge / 2,
        child: Transform.scale(
          scale: lerpDouble(
            1,
            _HeaderMetrics.smallBadge / _HeaderMetrics.badge,
            collapse,
          ),
          child: MatchBadgeHero(
            matchId: match.id,
            isHome: isHome,
            child: MatchTeamBadge(
              name: name,
              logo: isHome == ownIsHome ? ownTeam?.logoDesign : null,
              size: _HeaderMetrics.badge,
            ),
          ),
        ),
      );
    }

    Widget name({required bool isHome}) => Positioned(
          left: isHome ? 68 - _HeaderMetrics.nameWidth / 2 : null,
          right: isHome ? null : 68 - _HeaderMetrics.nameWidth / 2,
          width: _HeaderMetrics.nameWidth,
          top: metrics.top + 136 - 60 * collapse,
          child: _Fading(
            opacity: _gone(1 / 3.5),
            child: Text(
              (isHome ? match.homeTeam : match.awayTeam) ?? '?',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: _HeaderMetrics.nameStyle(context),
            ),
          ),
        );

    return [
      name(isHome: true),
      name(isHome: false),
      side(isHome: true),
      side(isHome: false),
      _collapsedCenter(context, centerY, width),
      Positioned(
        left: 104,
        right: 104,
        top: centerY - 40,
        height: 80,
        child: _Fading(
          opacity: _gone(.4),
          child: Transform.scale(
            scale: 1 - .3 * collapse,
            child: Center(
              child:
                  page.center ?? Text('VS', style: _displayStyle(context, 32)),
            ),
          ),
        ),
      ),
    ];
  }

  /// A training has no teams to show, so it is named instead.
  List<Widget> _training(BuildContext context, AppLocalizations l10n) {
    final category = page.match.category?.trim() ?? '';
    return [
      Positioned(
        left: 24,
        right: 24,
        top: metrics.top + 64 - 60 * collapse,
        height: 64,
        child: _Fading(
          opacity: _gone(.4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              l10n.eventTraining,
              style: _displayStyle(context, 56),
            ),
          ),
        ),
      ),
      if (category.isNotEmpty)
        Positioned(
          left: 24,
          right: 24,
          top: metrics.top + 136 - 60 * collapse,
          child: _Fading(
            opacity: _gone(1 / 3.5),
            child: Text(
              category,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _HeaderMetrics.categoryStyle(context),
            ),
          ),
        ),
      _collapsedCenter(context, metrics.buttonCenter, 0),
    ];
  }

  Widget _collapsedCenter(BuildContext context, double y, double width) =>
      Positioned(
        left: 72,
        right: 72,
        top: y - 24,
        height: 48,
        child: _Fading(
          opacity: (collapse * 2.5 - 1.5).clamp(0.0, 1.0),
          child: Center(
            child: page.collapsedCenter ??
                Text(
                  DateHelper.getFormattedTime(page.match.date),
                  style: _displayStyle(context, 24),
                ),
          ),
        ),
      );

  TextStyle _displayStyle(BuildContext context, double size) =>
      (Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light)
          .h2
          .copyWith(
        fontSize: size,
        height: 1,
        letterSpacing: -.035 * size,
        fontWeight: FontWeight.w800,
        color: AppColors.of(context).dirt,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// Fades its child, and takes it away from touch and screen readers once it
/// cannot be seen.
class _Fading extends StatelessWidget {
  final double opacity;
  final Widget child;

  const _Fading({required this.opacity, required this.child});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: opacity < .5,
        child: ExcludeSemantics(
          excluding: opacity == 0,
          child: Opacity(opacity: opacity, child: child),
        ),
      );
}
