/// Billable calendar nights: check-in is included and checkout is excluded.
/// Calendar dates use UTC arithmetic so daylight-saving changes cannot alter
/// the number of nights selected in the date picker.
List<DateTime> billableStayNights(DateTime? checkIn, DateTime? checkOut) {
  if (checkIn == null || checkOut == null) return const [];
  final start = DateTime.utc(checkIn.year, checkIn.month, checkIn.day);
  final end = DateTime.utc(checkOut.year, checkOut.month, checkOut.day);
  final count = end.difference(start).inDays;
  if (count <= 0) return const [];
  return List.generate(count, (index) => start.add(Duration(days: index)));
}
