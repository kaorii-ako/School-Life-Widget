import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'token_store.dart';

// Credentials loaded from assets/credentials.json (gitignored).
// Copy assets/credentials.template.json → assets/credentials.json and fill in your values.
const _redirectPort = 8765;
const _redirectUri = 'http://localhost:$_redirectPort/oauth/callback';

const _scopes = [
  'https://www.googleapis.com/auth/classroom.coursework.me.readonly',
  'https://www.googleapis.com/auth/classroom.announcements.readonly',
  'https://www.googleapis.com/auth/calendar.readonly',
  'https://mail.google.com/',
];

class OAuthService {
  static final _dio = Dio();
  static String? _clientId;
  static String? _clientSecret;

  static Future<void> _loadCredentials() async {
    if (_clientId != null) return;
    final json = await rootBundle.loadString('assets/credentials.json');
    final data = jsonDecode(json) as Map<String, dynamic>;
    _clientId = data['google_client_id'] as String;
    _clientSecret = data['google_client_secret'] as String;
  }

  static Future<bool> connectGoogle() async {
    await _loadCredentials();

    final authUrl = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': _clientId!,
      'redirect_uri': _redirectUri,
      'response_type': 'code',
      'scope': _scopes.join(' '),
      'access_type': 'offline',
      'prompt': 'consent',
    });

    final code = await _captureOAuthCode(authUrl);
    if (code == null) return false;

    try {
      final response = await _dio.post(
        'https://oauth2.googleapis.com/token',
        data: {
          'code': code,
          'client_id': _clientId,
          'client_secret': _clientSecret,
          'redirect_uri': _redirectUri,
          'grant_type': 'authorization_code',
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final expiry = DateTime.now().add(
        Duration(seconds: response.data['expires_in'] as int),
      );
      await TokenStore.saveGoogleTokens(
        accessToken: response.data['access_token'],
        refreshToken: response.data['refresh_token'],
        expiry: expiry,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> getFreshAccessToken() async {
    final expiry = await TokenStore.getGoogleTokenExpiry();
    final accessToken = await TokenStore.getGoogleAccessToken();

    if (expiry != null &&
        accessToken != null &&
        DateTime.now().isBefore(expiry.subtract(const Duration(minutes: 1)))) {
      return accessToken;
    }

    return _refreshAccessToken();
  }

  static Future<String?> _refreshAccessToken() async {
    await _loadCredentials();
    final refreshToken = await TokenStore.getGoogleRefreshToken();
    if (refreshToken == null) return null;

    try {
      final response = await _dio.post(
        'https://oauth2.googleapis.com/token',
        data: {
          'refresh_token': refreshToken,
          'client_id': _clientId,
          'client_secret': _clientSecret,
          'grant_type': 'refresh_token',
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final expiry = DateTime.now().add(
        Duration(seconds: response.data['expires_in'] as int),
      );
      await TokenStore.saveGoogleTokens(
        accessToken: response.data['access_token'],
        refreshToken: refreshToken,
        expiry: expiry,
      );
      return response.data['access_token'];
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _captureOAuthCode(Uri authUrl) async {
    final completer = Completer<String?>();
    HttpServer? server;

    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, _redirectPort);

      if (!await launchUrl(authUrl, mode: LaunchMode.externalApplication)) {
        return null;
      }

      server.listen((req) async {
        final code = req.uri.queryParameters['code'];
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.html
          ..write(
            '<html><body style="font-family:sans-serif;text-align:center;padding:40px">'
            '<h2>Connected! ✓</h2><p>You can close this tab.</p></body></html>',
          );
        await req.response.close();
        if (!completer.isCompleted) completer.complete(code);
      });

      return await completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => null,
      );
    } finally {
      await server?.close();
    }
  }
}
