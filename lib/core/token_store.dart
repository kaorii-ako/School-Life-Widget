import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStore {
  static const _storage = FlutterSecureStorage(
    wOptions: WindowsOptions(useBackwardCompatibility: false),
  );

  static const _googleAccessToken = 'google_access_token';
  static const _googleRefreshToken = 'google_refresh_token';
  static const _googleTokenExpiry = 'google_token_expiry';
  static const _githubPat = 'github_pat';

  static Future<void> saveGoogleTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    await Future.wait([
      _storage.write(key: _googleAccessToken, value: accessToken),
      _storage.write(key: _googleRefreshToken, value: refreshToken),
      _storage.write(key: _googleTokenExpiry, value: expiry.toIso8601String()),
    ]);
  }

  static Future<String?> getGoogleAccessToken() =>
      _storage.read(key: _googleAccessToken);

  static Future<String?> getGoogleRefreshToken() =>
      _storage.read(key: _googleRefreshToken);

  static Future<DateTime?> getGoogleTokenExpiry() async {
    final val = await _storage.read(key: _googleTokenExpiry);
    return val != null ? DateTime.tryParse(val) : null;
  }

  static Future<void> saveGithubPat(String pat) =>
      _storage.write(key: _githubPat, value: pat);

  static Future<String?> getGithubPat() => _storage.read(key: _githubPat);

  static Future<bool> isGoogleConnected() async {
    final token = await getGoogleRefreshToken();
    return token != null && token.isNotEmpty;
  }

  static Future<bool> isGithubConnected() async {
    final pat = await getGithubPat();
    return pat != null && pat.isNotEmpty;
  }

  static Future<void> clearGoogle() async {
    await Future.wait([
      _storage.delete(key: _googleAccessToken),
      _storage.delete(key: _googleRefreshToken),
      _storage.delete(key: _googleTokenExpiry),
    ]);
  }

  static Future<void> clearGithub() => _storage.delete(key: _githubPat);
}
