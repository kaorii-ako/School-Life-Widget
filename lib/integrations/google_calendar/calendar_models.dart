class CalendarEvent {
  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final String? colorHex;
  final bool isAllDay;

  const CalendarEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.colorHex,
    required this.isAllDay,
  });

  bool get isNow =>
      DateTime.now().isAfter(start) && DateTime.now().isBefore(end);

  bool get isUpcoming =>
      start.isAfter(DateTime.now()) &&
      start.difference(DateTime.now()).inMinutes <= 30;
}
