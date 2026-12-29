import 'package:intl/intl.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/user_details.dart';

/// "i dag", "i går" or "21. dec.".
String fineDay(AppLocalizations l10n, DateTime date, {DateTime? now}) {
  final local = date.toLocal();
  final today = now ?? DateTime.now();
  // Counted in UTC, so a change to or from summer time is still one day.
  final days = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(local.year, local.month, local.day))
      .inDays;
  if (days == 0) return l10n.fineToday;
  if (days == 1) return l10n.fineYesterday;
  final locale = l10n.localeName;
  return DateFormat(locale == 'da' ? 'd. MMM' : 'd MMM', locale).format(local);
}

/// "dec." under the day in a fine's date badge.
String fineMonth(AppLocalizations l10n, DateTime date) =>
    DateFormat('MMM', l10n.localeName).format(date.toLocal());

/// "Dig", or the player's first name.
String fineName(AppLocalizations l10n, UserDetails user, int? currentUserId) =>
    user.id == currentUserId ? l10n.fineYou : firstNameOf(user.name);

/// "Dig og Jonas", "Dig, Jonas og Sofie" or "Dig, Jonas og 3 andre".
String fineNames(AppLocalizations l10n, List<String> names) {
  if (names.isEmpty) return l10n.fineTypesNone;
  if (names.length == 1) return names.single;
  if (names.length > 3) {
    return l10n.fineNamesMore(names.take(2).join(', '), names.length - 2);
  }
  return l10n.fineNamesTwo(
    names.take(names.length - 1).join(', '),
    names.last,
  );
}

/// An amount that is never split over two lines.
String unbroken(String text) => text.replaceAll(' ', '\u00a0');
