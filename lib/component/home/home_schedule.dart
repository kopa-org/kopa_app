import 'package:kopa/model/match_details.dart';

/// An event stays at the top of Home while it is being played.
const _eventLength = Duration(hours: 2);

/// Events still to come or going on now, earliest first.
List<MatchDetails> upcomingEvents(
        List<MatchDetails> events, DateTime now) =>
    events
        .where((event) =>
            !event.hasMatchBeenPlayed &&
            event.date.add(_eventLength).isAfter(now))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

/// Played matches (kickoff plus two hours ago) still missing a final score,
/// most recent first. The Season Wrapped waits for these.
List<MatchDetails> matchesMissingResult(
  List<MatchDetails> matches,
  DateTime now,
) =>
    matches
        .where((match) =>
            match.isMatch &&
            !match.hasFinalScore &&
            !match.date.add(_eventLength).isAfter(now))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

DateTime dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

/// Seven days in a row in the strip on Home, the first one starting today.
class HomeWeek {
  final List<DateTime> days;

  const HomeWeek(this.days);

  DateTime get first => days.first;
  DateTime get last => days.last;

  bool contains(DateTime date) => days.contains(dayOf(date));
}

/// The weeks from today until the last of [upcoming], at least one.
List<HomeWeek> homeWeeks(List<MatchDetails> upcoming, DateTime now) {
  // A match that began before midnight still belongs to its own day.
  final start = upcoming.isEmpty || upcoming.first.date.isAfter(dayOf(now))
      ? dayOf(now)
      : dayOf(upcoming.first.date);
  final end = upcoming.isEmpty ? start : dayOf(upcoming.last.date);
  return [
    for (var from = start;
        !from.isAfter(end);
        from = DateTime(from.year, from.month, from.day + 7))
      HomeWeek([
        for (var i = 0; i < 7; i++)
          DateTime(from.year, from.month, from.day + i),
      ]),
  ];
}
