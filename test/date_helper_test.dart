import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kopa/helpers/date_helper.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('da_DK');
  });

  test('backend timestamps without a zone are read as UTC', () {
    final expected = DateTime.utc(2026, 12, 26, 10, 38, 8);
    for (final value in ['2026-12-26T10:38:08', '2026-12-26T10:38:08Z']) {
      final parsed = DateHelper.parseServerTimestamp(value);
      expect(parsed.isAtSameMomentAs(expected), isTrue, reason: value);
      expect(parsed.isUtc, isFalse);
    }
  });

  test('formats DateTime clock values without implicit offset conversion', () {
    expect(
      DateHelper.getFormattedTime(DateTime.utc(2026, 8, 17, 20)),
      '20:00',
    );
    expect(
      DateHelper.getFormattedShortWeekdayDate(
        DateTime.utc(2026, 8, 17, 20),
      ),
      'man. 17. aug.',
    );
  });
}
