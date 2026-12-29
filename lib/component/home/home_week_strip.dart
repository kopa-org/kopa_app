import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kopa/component/home/home_schedule.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';
import 'package:kopa/theme/spacing.dart';

/// The coming weeks, seven days at a time from today. Days with a match have
/// a green dot, trainings a blue one; tapping a day shows its event below, and
/// an event swiped to below brings its week here.
class HomeWeekStrip extends StatefulWidget {
  /// Events to come, earliest first.
  final List<MatchDetails> events;
  final MatchDetails selected;
  final ValueChanged<MatchDetails> onSelected;
  final DateTime now;

  const HomeWeekStrip({
    super.key,
    required this.events,
    required this.selected,
    required this.onSelected,
    required this.now,
  });

  @override
  State<HomeWeekStrip> createState() => _HomeWeekStripState();
}

class _HomeWeekStripState extends State<HomeWeekStrip> {
  /// More dots than this would not fit; they slide along instead.
  static const _maxDots = 7;

  late List<HomeWeek> _weeks = homeWeeks(widget.events, widget.now);
  late int _page = _pageOf(widget.selected);
  late final _pages = PageController(initialPage: _page);

  /// The event a swiped week chose. It can lie in a later week, when the one
  /// shown is empty.
  int? _chosenByWeek;

  /// On the way to the week of an event chosen elsewhere; the weeks passed
  /// must not choose their own.
  bool _following = false;
  int _follows = 0;

  int _pageOf(MatchDetails event) {
    final page = _weeks.indexWhere((week) => week.contains(event.date));
    return page < 0 ? 0 : page;
  }

  @override
  void didUpdateWidget(HomeWeekStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _weeks = homeWeeks(widget.events, widget.now);
    if (_page >= _weeks.length) {
      _page = _weeks.length - 1;
      // The pager corrects itself to the last page it still has.
    }
    if (oldWidget.selected.id == widget.selected.id) return;
    final chosenHere = _chosenByWeek == widget.selected.id;
    _chosenByWeek = null;
    if (!chosenHere && _pageOf(widget.selected) != _page) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  Future<void> _follow() async {
    if (!mounted || !_pages.hasClients) return;
    final follow = ++_follows;
    _following = true;
    await _goTo(_pageOf(widget.selected));
    if (follow == _follows) _following = false;
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  List<MatchDetails> _eventsOn(DateTime day) => [
        for (final event in widget.events)
          if (dayOf(event.date) == day) event,
      ];

  /// Another week: keep the chosen event when it is there, otherwise show the
  /// first one from that week on.
  void _showPage(int page) {
    setState(() => _page = page);
    if (_following || _pageOf(widget.selected) == page) return;
    final event = widget.events.firstWhere(
      (event) => !dayOf(event.date).isBefore(_weeks[page].first),
      orElse: () => widget.events.last,
    );
    if (event.id == widget.selected.id) return;
    _chosenByWeek = event.id;
    widget.onSelected(event);
  }

  /// A day with two events shows the other one when tapped again.
  void _pickDay(List<MatchDetails> events) {
    final at = events.indexWhere((event) => event.id == widget.selected.id);
    widget.onSelected(events[(at + 1) % events.length]);
  }

  Future<void> _goTo(int page) async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      await _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _months(AppLocalizations l10n) {
    final week = _weeks[_page];
    final first = DateHelper.getMonthName(week.first);
    if (week.first.month == week.last.month) return first;
    return l10n.homeTwoMonths(
      first,
      DateFormat('MMMM', l10n.localeName).format(week.last),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final animate = !MediaQuery.disableAnimationsOf(context);
    final dots = _weeks.length.clamp(1, _maxDots);
    final firstDot = (_page - dots ~/ 2).clamp(0, _weeks.length - dots);

    return MediaQuery.withClampedTextScaling(
      // A week has to fit side by side. Every day reads its full date aloud,
      // and the card below repeats it in letters that do grow.
      maxScaleFactor: 1.2,
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  _months(l10n),
                  style: sizedText(context, 20, FontWeight.w700, spacing: -.6),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(62),
              child: PageView.builder(
                key: const ValueKey('home-week-strip'),
                controller: _pages,
                itemCount: _weeks.length,
                onPageChanged: _showPage,
                itemBuilder: (context, page) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
                  child: Row(
                    children: [
                      for (final day in _weeks[page].days)
                        Expanded(child: _day(context, l10n, day)),
                    ],
                  ),
                ),
              ),
            ),
            // Dots for one single week say nothing.
            SizedBox(
              height: 20,
              child: _weeks.length < 2
                  ? null
                  : OverflowBox(
                      // The dots are small; what can be tapped is not.
                      maxHeight: 48,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = firstDot; i < firstDot + dots; i++)
                            Semantics(
                              button: true,
                              selected: i == _page,
                              label: l10n.homeWeekLabel(
                                DateHelper.getFormattedMatchDate(
                                    _weeks[i].first),
                                DateHelper.getFormattedMatchDate(
                                    _weeks[i].last),
                              ),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _goTo(i),
                                child: SizedBox(
                                  width: 28,
                                  height: 48,
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: animate
                                          ? const Duration(milliseconds: 300)
                                          : Duration.zero,
                                      width: i == _page ? 18 : 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: colors.dirt.withValues(
                                          alpha: i == _page ? 1 : .35,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _day(BuildContext context, AppLocalizations l10n, DateTime day) {
    final colors = AppColors.of(context);
    final events = _eventsOn(day);
    final selected = events.any((event) => event.id == widget.selected.id);
    final color = selected ? colors.white : colors.dirt;
    final weekday = DateHelper.getFormattedMatchDate(day);

    return Semantics(
      key: ValueKey('home-day-${day.year}-${day.month}-${day.day}'),
      button: events.isNotEmpty,
      selected: selected,
      label: [
        weekday,
        for (final event in events)
          event.isTraining ? l10n.eventTraining : event.matchName,
      ].join(', '),
      onTap: events.isEmpty ? null : () => _pickDay(events),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: events.isEmpty ? null : () => _pickDay(events),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 46),
            height: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? colors.dirt
                  : events.isEmpty
                      ? AppColors.transparent
                      : colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  weekday.substring(0, 3),
                  maxLines: 1,
                  style: sizedText(context, 12, FontWeight.w600,
                      height: 1.1, color: color),
                ),
                const SizedBox(height: 3),
                Text(
                  '${day.day}',
                  maxLines: 1,
                  style: sizedText(context, 18, FontWeight.w800,
                      height: 1.1, color: color),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 3,
                  children: [
                    if (events.isEmpty) const SizedBox(height: 6),
                    for (final event in events.take(3))
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: event.isTraining
                              ? colors.trainingDot
                              : colors.grass,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
