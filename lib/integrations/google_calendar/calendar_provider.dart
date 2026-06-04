import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/oauth_service.dart';
import 'calendar_models.dart';

final calendarProvider = AsyncNotifierProvider<CalendarNotifier, List<CalendarEvent>>(
  CalendarNotifier.new,
);

class CalendarNotifier extends AsyncNotifier<List<CalendarEvent>> {
  static final _dio = Dio(BaseOptions(baseUrl: 'https://www.googleapis.com/calendar/v3'));

  @override
  Future<List<CalendarEvent>> build() async {
    ref.keepAlive();
    return _fetchToday();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchToday);
  }

  Future<List<CalendarEvent>> _fetchToday() async {
    final token = await OAuthService.getFreshAccessToken();
    if (token == null) return [];

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final res = await _dio.get(
      '/calendars/primary/events',
      queryParameters: {
        'timeMin': startOfDay.toUtc().toIso8601String(),
        'timeMax': endOfDay.toUtc().toIso8601String(),
        'singleEvents': true,
        'orderBy': 'startTime',
      },
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    final items = (res.data['items'] as List? ?? []);
    return items.map((item) {
      final startData = item['start'];
      final endData = item['end'];
      final isAllDay = startData['date'] != null;

      final start = isAllDay
          ? DateTime.parse(startData['date'])
          : DateTime.parse(startData['dateTime']).toLocal();
      final end = isAllDay
          ? DateTime.parse(endData['date'])
          : DateTime.parse(endData['dateTime']).toLocal();

      return CalendarEvent(
        id: item['id'] as String,
        title: item['summary'] as String? ?? 'Untitled',
        start: start,
        end: end,
        colorHex: item['colorId'] != null ? _colorIdToHex(item['colorId']) : null,
        isAllDay: isAllDay,
      );
    }).toList();
  }

  String _colorIdToHex(String colorId) {
    const map = {
      '1': '#a4bdfc', '2': '#7ae7bf', '3': '#dbadff', '4': '#ff887c',
      '5': '#fbd75b', '6': '#ffb878', '7': '#46d6db', '8': '#e1e1e1',
      '9': '#5484ed', '10': '#51b749', '11': '#dc2127',
    };
    return map[colorId] ?? '#64b4ff';
  }
}
