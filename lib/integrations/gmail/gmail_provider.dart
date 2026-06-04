import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/oauth_service.dart';

class GmailData {
  final int unreadCount;
  const GmailData({required this.unreadCount});
}

final gmailProvider = AsyncNotifierProvider<GmailNotifier, GmailData>(
  GmailNotifier.new,
);

class GmailNotifier extends AsyncNotifier<GmailData> {
  static final _dio = Dio(BaseOptions(baseUrl: 'https://gmail.googleapis.com/gmail/v1'));

  @override
  Future<GmailData> build() async {
    ref.keepAlive();
    return _fetch();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<GmailData> _fetch() async {
    final token = await OAuthService.getFreshAccessToken();
    if (token == null) return const GmailData(unreadCount: 0);

    final res = await _dio.get(
      '/users/me/labels/INBOX',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    final unread = res.data['messagesUnread'] as int? ?? 0;
    return GmailData(unreadCount: unread);
  }
}
