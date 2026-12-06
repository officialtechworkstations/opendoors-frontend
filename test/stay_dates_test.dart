import 'package:flutter_test/flutter_test.dart';
import 'package:opendoors/utils/stay_dates.dart';

void main() {
  test('24th to 25th is one night and excludes checkout', () {
    expect(billableStayNights(DateTime(2026, 12, 24), DateTime(2026, 12, 25)),
        [DateTime.utc(2026, 12, 24)]);
  });

  test('month and year boundaries preserve the correct number of nights', () {
    expect(billableStayNights(DateTime(2026, 1, 31), DateTime(2026, 2, 2)),
        [DateTime.utc(2026, 1, 31), DateTime.utc(2026, 2, 1)]);
    expect(
        billableStayNights(DateTime(2026, 12, 31), DateTime(2027, 1, 2)).length,
        2);
  });

  test('leap-day stays include February 29 without charging checkout', () {
    expect(billableStayNights(DateTime(2028, 2, 28), DateTime(2028, 3, 1)),
        [DateTime.utc(2028, 2, 28), DateTime.utc(2028, 2, 29)]);
  });

  test('time of day does not change the calendar-night count', () {
    expect(
        billableStayNights(DateTime(2026, 3, 7, 23), DateTime(2026, 3, 9, 1))
            .length,
        2);
  });

  test('incomplete, same-day and reversed ranges have no billable nights', () {
    final date = DateTime(2026, 12, 24);
    expect(billableStayNights(null, date), isEmpty);
    expect(billableStayNights(date, null), isEmpty);
    expect(billableStayNights(date, date), isEmpty);
    expect(billableStayNights(DateTime(2026, 12, 25), date), isEmpty);
  });
}
