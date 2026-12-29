import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/l10n/current_l10n.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// "6. dec.", with the year for a match in another year.
String statDate(DateTime date) {
  final danish = currentL10n.localeName == 'da';
  final year = date.year == DateTime.now().year ? '' : ' y';
  return DateFormat(
          danish ? 'd. MMM$year' : 'd MMM$year', currentL10n.localeName)
      .format(date);
}

/// "2,6" in Danish, "2.6" in English.
String statDecimal(double value) =>
    NumberFormat('0.0', currentL10n.localeName).format(value);

/// "+9", "−2" or "0", with a real minus sign.
String statSigned(int value) =>
    value > 0 ? '+$value' : (value < 0 ? '−${value.abs()}' : '0');

/// "Nr. 1" or "Delt nr. 2".
String placingLabel(AppLocalizations l10n, ({int rank, bool shared}) placing) =>
    placing.shared
        ? l10n.statisticsRankShared(placing.rank)
        : l10n.statisticsRank(placing.rank);

extension StatText on BuildContext {
  AppColors get colors => AppColors.of(this);

  AppTextStyles get styles =>
      Theme.of(this).extension<AppTextStyles>() ?? AppTextStyles.light;

  /// Body text in the sizes and weights the statistics use.
  TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w400,
    double height = 1.25,
    double spacing = 0,
    Color? color,
  }) =>
      styles.body.copyWith(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: spacing,
        color: color ?? colors.dirt,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  Duration motion(int milliseconds) => MediaQuery.disableAnimationsOf(this)
      ? Duration.zero
      : Duration(milliseconds: milliseconds);
}

/// A number that is the picture itself. It grows a little with the text
/// size and shrinks to fit, so it never pushes the layout apart.
class BigNumber extends StatelessWidget {
  final String value;
  final double size;
  final Color? color;

  const BigNumber(this.value, {super.key, required this.size, this.color});

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          maxLines: 1,
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: size > 40 ? 1.15 : 1.35),
          style: context.text(
            size,
            weight: FontWeight.w800,
            height: 1,
            spacing: -.03 * size,
            color: color,
          ),
        ),
      );
}

/// Slides its child up a little the first time it is shown.
class RiseIn extends StatefulWidget {
  final int delay;
  final Widget child;

  const RiseIn({super.key, this.delay = 0, required this.child});

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 500 + widget.delay),
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay / (500 + widget.delay),
      1,
      curve: Curves.easeOutCubic,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _curve,
        child: AnimatedBuilder(
          animation: _curve,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 12 * (1 - _curve.value)),
            child: child,
          ),
          child: widget.child,
        ),
      );
}

/// The white pill with the page's tabs; the chosen one is dark.
class StatTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  const StatTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 52,
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: const StadiumBorder(),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: context.motion(280),
            curve: Curves.easeOutCubic,
            alignment: Alignment(
              labels.length < 2 ? 0 : -1 + 2 * selected / (labels.length - 1),
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: colors.dirt,
                    shape: const StadiumBorder(),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (i, label) in labels.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    label: label,
                    onTap: () => onSelected(i),
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: ValueKey('statistics-tab-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(i),
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedDefaultTextStyle(
                            duration: context.motion(200),
                            style: context.text(
                              15,
                              weight: i == selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: i == selected ? colors.white : colors.dirt,
                            ),
                            child: Text(label, maxLines: 1),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The top of a page opened from the statistics: a round back button and,
/// if there is one, the title in the middle.
class StatSubpageHeader extends StatelessWidget {
  final String? title;

  const StatSubpageHeader({super.key, this.title});

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Row(
      children: [
        RoundIconButton(
          icon: KopaIcons.chevronLeft,
          label: AppLocalizations.of(context)!.uiBack,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        if (title != null)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: context.styles.sectionHeader,
                ),
              ),
            ),
          )
        else
          const Spacer(),
        const SizedBox(width: 48),
      ],
    );
  }
}

/// A flat bar that fills up to [fraction].
class StatBar extends StatelessWidget {
  final double fraction;
  final Color color;
  final double height;
  final double radius;

  /// Fill from the right, for the left half of a comparison.
  final bool fromRight;

  const StatBar({
    super.key,
    required this.fraction,
    required this.color,
    this.height = 12,
    this.radius = 4,
    this.fromRight = false,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          height: height,
          color: context.colors.background,
          alignment: fromRight ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: context.motion(500),
            curve: Curves.easeOutCubic,
            widthFactor: fraction.clamp(0.0, 1.0),
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          ),
        ),
      );
}

/// A chart with a column per match, oldest first. It shows the latest ten;
/// a season can have thirty or more, and the older ones are a swipe or a tap
/// on the arrow away.
class MatchColumns extends StatefulWidget {
  static const perPage = 10;

  /// Fewer matches than this keep the column width and leave room at the
  /// end, instead of a single column across the whole card.
  static const _leastColumns = 7;

  final int count;
  final int selected;
  final ValueChanged<int> onSelected;
  final double height;
  final Color selectedColor;

  /// What a screen reader says for a match.
  final String Function(int index) labelOf;

  /// [width] is the width of a block. [appear] runs from 0 to 1 while the
  /// column's blocks pop up.
  final Widget Function(
    BuildContext context,
    int index,
    double width,
    double appear,
  ) builder;

  const MatchColumns({
    super.key,
    required this.count,
    required this.selected,
    required this.onSelected,
    required this.height,
    required this.selectedColor,
    required this.labelOf,
    required this.builder,
  });

  @override
  State<MatchColumns> createState() => _MatchColumnsState();
}

class _MatchColumnsState extends State<MatchColumns> {
  final _controller = ScrollController();
  double _columnWidth = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _showSelected(animate: false));
  }

  @override
  void didUpdateWidget(MatchColumns old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected || old.count != widget.count) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showSelected());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Matches newer than the last one on screen.
  int get _newerHidden => !_controller.hasClients || _columnWidth == 0
      ? 0
      : (_controller.offset / _columnWidth)
          .round()
          .clamp(0, math.max(0, widget.count - MatchColumns.perPage));

  void _showSelected({bool animate = true}) {
    if (!mounted || !_controller.hasClients) return;
    final fromEnd = widget.count - 1 - widget.selected;
    final hidden = _newerHidden;
    if (fromEnd >= hidden && fromEnd < hidden + MatchColumns.perPage) return;
    _scrollTo(fromEnd - MatchColumns.perPage ~/ 2, animate: animate);
  }

  void _scrollTo(int newerHidden, {bool animate = true}) {
    final target = (newerHidden * _columnWidth)
        .clamp(0.0, _controller.position.maxScrollExtent);
    final duration = context.motion(350);
    if (animate && duration > Duration.zero) {
      _controller.animateTo(target,
          duration: duration, curve: Curves.easeOutCubic);
    } else {
      _controller.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scrolls = widget.count > MatchColumns.perPage;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = widget.count
            .clamp(MatchColumns._leastColumns, MatchColumns.perPage);
        _columnWidth = constraints.maxWidth / columns;

        return TweenAnimationBuilder(
          tween: Tween<double>(begin: 0, end: 1),
          duration: context.motion(1000),
          builder: (context, progress, _) => Column(
            children: [
              SizedBox(
                height: widget.height,
                child: ListView.builder(
                  controller: _controller,
                  scrollDirection: Axis.horizontal,
                  // Starts at the newest, at the end.
                  reverse: scrolls,
                  physics: scrolls
                      ? _ColumnSnap(_columnWidth)
                      : const NeverScrollableScrollPhysics(),
                  itemExtent: _columnWidth,
                  itemCount: widget.count,
                  itemBuilder: (context, i) {
                    final index = scrolls ? widget.count - 1 - i : i;
                    final place =
                        scrolls ? MatchColumns.perPage - 1 - i : index;
                    final start = .045 * place.clamp(0, 10);
                    return _column(
                      context,
                      index,
                      ((progress - start) / .5).clamp(0.0, 1.0),
                    );
                  },
                ),
              ),
              if (scrolls)
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => _range(context),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _column(BuildContext context, int index, double appear) {
    final selected = index == widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      label: widget.labelOf(index),
      onTap: () => widget.onSelected(index),
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('match-column-$index'),
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onSelected(index),
        child: AnimatedContainer(
          duration: context.motion(200),
          decoration: BoxDecoration(
            color: selected
                ? widget.selectedColor
                : widget.selectedColor.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: widget.builder(
            context,
            index,
            math.min(30, _columnWidth - 4),
            appear,
          ),
        ),
      ),
    );
  }

  Widget _range(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hidden = _newerHidden;
    final last = widget.count - hidden;
    final first = last - MatchColumns.perPage + 1;
    return Row(
      children: [
        IconButton(
          tooltip: l10n.statisticsChartOlder,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          onPressed:
              first > 1 ? () => _scrollTo(hidden + MatchColumns.perPage) : null,
          icon: KopaIcon(
            KopaIcons.chevronLeft,
            size: 18,
            color: first > 1 ? context.colors.dirt : context.colors.grey3,
          ),
        ),
        Expanded(
          child: Text(
            l10n.statisticsChartRange(first, last, widget.count),
            textAlign: TextAlign.center,
            style: context.text(14, weight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: l10n.statisticsChartNewer,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          onPressed: hidden > 0
              ? () => _scrollTo(hidden - MatchColumns.perPage)
              : null,
          icon: KopaIcon(
            KopaIcons.chevronRight,
            size: 18,
            color: hidden > 0 ? context.colors.dirt : context.colors.grey3,
          ),
        ),
      ],
    );
  }
}

/// Comes to rest with whole columns on screen.
class _ColumnSnap extends ScrollPhysics {
  final double width;

  const _ColumnSnap(this.width, {super.parent});

  @override
  _ColumnSnap applyTo(ScrollPhysics? ancestor) =>
      _ColumnSnap(width, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (width <= 0 || position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final natural = super.createBallisticSimulation(position, velocity);
    final end = natural == null ? position.pixels : natural.x(double.infinity);
    final target =
        ((end.isFinite ? end : position.pixels) / width).round() * width;
    final clamped =
        target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((clamped - position.pixels).abs() < toleranceFor(position).distance) {
      return null;
    }
    return ScrollSpringSimulation(spring, position.pixels, clamped, velocity,
        tolerance: toleranceFor(position));
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// One block in a [MatchColumns] column; pops up as [appear] goes to 1.
class ColumnBlock extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final Color? color;
  final Color? textColor;
  final int? value;
  final double appear;

  const ColumnBlock({
    super.key,
    required this.width,
    required this.height,
    required this.appear,
    this.radius = 6,
    this.color,
    this.textColor,
    this.value,
  });

  /// Dashes in place of a block: not there.
  const ColumnBlock.absent({
    super.key,
    required this.width,
    required this.height,
    required this.appear,
  })  : color = null,
        textColor = null,
        value = null,
        radius = 6;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    final value = this.value;
    final block = SizedBox(
      width: width,
      height: height,
      child: color == null
          ? CustomPaint(
              painter: DashedBoxPainter(context.colors.grey5, radius: radius),
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(radius),
              ),
              child: value == null
                  ? null
                  : Center(
                      child: Text(
                        '$value',
                        // Read out in full by the column, and written out
                        // under the chart.
                        textScaler: TextScaler.noScaling,
                        style: context.text(
                          14,
                          weight: FontWeight.w800,
                          height: 1,
                          color: textColor,
                        ),
                      ),
                    ),
            ),
    );
    if (appear >= 1) return block;
    return Opacity(
      opacity: appear.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: Curves.easeOutBack.transform(appear),
        child: block,
      ),
    );
  }
}

class DashedBoxPainter extends CustomPainter {
  final Color color;
  final double radius;

  const DashedBoxPainter(this.color, {this.radius = 6});

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(1),
        Radius.circular(radius - 1),
      ));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final metric in outline.computeMetrics()) {
      final count = (metric.length / 7.5).round();
      final step = metric.length / count;
      for (var i = 0; i < count; i++) {
        canvas.drawPath(
          metric.extractPath(i * step, i * step + step * .58),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(DashedBoxPainter old) =>
      old.color != color || old.radius != radius;
}

/// The match chosen in a chart, written out under it.
class ChosenMatch extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String detail;
  final String score;

  const ChosenMatch({
    super.key,
    this.leading,
    required this.title,
    required this.detail,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final leading = this.leading;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.track)),
        ),
        child: Row(
          spacing: Spacing.itemGap,
          children: [
            if (leading != null) leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text(16, weight: FontWeight.w600),
                  ),
                  Text(
                    detail,
                    style: context.text(
                      14,
                      height: 1.4,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              score,
              style: context.text(
                24,
                weight: FontWeight.w800,
                height: 1,
                spacing: -.72,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
