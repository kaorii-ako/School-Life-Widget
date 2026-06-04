import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/token_store.dart';

class GithubData {
  final int unreadNotifications;
  final int openPRs;
  final String? username;

  const GithubData({
    required this.unreadNotifications,
    required this.openPRs,
    this.username,
  });
}

final githubProvider = AsyncNotifierProvider<GithubNotifier, GithubData>(
  GithubNotifier.new,
);

class GithubNotifier extends AsyncNotifier<GithubData> {
  static final _dio = Dio(BaseOptions(
    baseUrl: 'https://api.github.com',
    headers: {'Accept': 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28'},
  ));

  @override
  Future<GithubData> build() async {
    ref.keepAlive();
    return _fetch();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<GithubData> _fetch() async {
    final pat = await TokenStore.getGithubPat();
    if (pat == null || pat.isEmpty) return const GithubData(unreadNotifications: 0, openPRs: 0);

    final headers = {'Authorization': 'Bearer $pat'};

    final results = await Future.wait([
      _dio.get('/notifications', options: Options(headers: headers)),
      _dio.get('/search/issues', queryParameters: {'q': 'is:pr is:open author:@me', 'per_page': 1}, options: Options(headers: headers)),
      _dio.get('/user', options: Options(headers: headers)),
    ]);

    final notifications = (results[0].data as List?)?.length ?? 0;
    final prs = results[1].data['total_count'] as int? ?? 0;
    final username = results[2].data['login'] as String?;

    return GithubData(
      unreadNotifications: notifications,
      openPRs: prs,
      username: username,
    );
  }
}
