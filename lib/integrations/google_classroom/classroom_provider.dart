import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/oauth_service.dart';
import 'classroom_models.dart';

final classroomProvider = AsyncNotifierProvider<ClassroomNotifier, List<ClassroomAssignment>>(
  ClassroomNotifier.new,
);

class ClassroomNotifier extends AsyncNotifier<List<ClassroomAssignment>> {
  static final _dio = Dio(BaseOptions(baseUrl: 'https://classroom.googleapis.com/v1'));

  @override
  Future<List<ClassroomAssignment>> build() async {
    ref.keepAlive();
    return _fetchAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchAll);
  }

  Future<List<ClassroomAssignment>> _fetchAll() async {
    final token = await OAuthService.getFreshAccessToken();
    if (token == null) return [];

    final headers = {'Authorization': 'Bearer $token'};

    final coursesRes = await _dio.get(
      '/courses',
      queryParameters: {'studentId': 'me', 'courseStates': 'ACTIVE'},
      options: Options(headers: headers),
    );

    final courses = (coursesRes.data['courses'] as List? ?? []);
    final assignments = <ClassroomAssignment>[];

    for (final course in courses) {
      final courseId = course['id'] as String;
      final courseName = course['name'] as String;

      try {
        final workRes = await _dio.get(
          '/courses/$courseId/courseWork',
          queryParameters: {'orderBy': 'dueDate asc', 'courseWorkStates': 'PUBLISHED'},
          options: Options(headers: headers),
        );

        final items = (workRes.data['courseWork'] as List? ?? []);
        for (final item in items) {
          final dueDate = _parseDueDate(item['dueDate'], item['dueTime']);
          if (dueDate != null && dueDate.isBefore(DateTime.now().subtract(const Duration(days: 7)))) {
            continue; // skip very old assignments
          }

          bool submitted = false;
          try {
            final subRes = await _dio.get(
              '/courses/$courseId/courseWork/${item['id']}/studentSubmissions',
              queryParameters: {'userId': 'me'},
              options: Options(headers: headers),
            );
            final subs = (subRes.data['studentSubmissions'] as List? ?? []);
            if (subs.isNotEmpty) {
              final state = subs.first['state'] as String? ?? '';
              submitted = state == 'TURNED_IN' || state == 'RETURNED';
            }
          } catch (_) {}

          assignments.add(ClassroomAssignment(
            id: item['id'] as String,
            courseId: courseId,
            courseName: courseName,
            title: item['title'] as String,
            dueDate: dueDate,
            submitted: submitted,
          ));
        }
      } catch (_) {}
    }

    assignments.sort((a, b) {
      if (a.dueDate == null && b.dueDate == null) return 0;
      if (a.dueDate == null) return 1;
      if (b.dueDate == null) return -1;
      return a.dueDate!.compareTo(b.dueDate!);
    });

    return assignments;
  }

  DateTime? _parseDueDate(dynamic date, dynamic time) {
    if (date == null) return null;
    return DateTime(
      date['year'] as int,
      date['month'] as int,
      date['day'] as int,
      time?['hours'] as int? ?? 23,
      time?['minutes'] as int? ?? 59,
    );
  }
}
