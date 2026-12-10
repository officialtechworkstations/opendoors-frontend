import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:opendoors/Api/config.dart';

class AuthSessionException implements Exception {
  const AuthSessionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthSession {
  AuthSession._();

  static const _secureStorage = FlutterSecureStorage();
  static final _storage = GetStorage();
  static Future<String?>? _refreshInProgress;

  static String? get accessToken {
    final value =
        (_storage.read('accessToken') ?? _storage.read('access_token'))
            ?.toString()
            .trim();
    return value == null || value.isEmpty ? null : value;
  }

  static Future<bool> saveTokens(
    Map<String, dynamic> response, {
    bool requireRefreshToken = false,
  }) async {
    final token = _stringValue(response['access_token'] ??
        response['accessToken'] ??
        response['token'] ??
        response['jwt']);
    if (token == null) {
      await _storage.remove('accessToken');
      await _storage.remove('access_token');
      await _storage.remove('accessTokenExpiresAt');
      await _secureStorage.delete(key: 'refreshToken');
      return false;
    }

    final normalizedToken = token.toLowerCase().startsWith('bearer ')
        ? token.substring(7).trim()
        : token;
    final expiresIn = _positiveInt(response['expires_in']) ?? 900;
    await _storage.write('accessToken', normalizedToken);
    await _storage.write(
      'accessTokenExpiresAt',
      DateTime.now().add(Duration(seconds: expiresIn)).millisecondsSinceEpoch,
    );

    final refreshToken = _stringValue(response['refresh_token']);
    if (requireRefreshToken && refreshToken == null) {
      await clear();
      return false;
    }
    if (refreshToken != null) {
      await _secureStorage.write(
        key: 'refreshToken',
        value: refreshToken,
      );
    } else {
      await _secureStorage.delete(key: 'refreshToken');
    }
    return true;
  }

  static Future<String?> tokenForRequest() async {
    final token = accessToken;
    if (token == null) return null;

    final expiresAt = int.tryParse(
      _storage.read('accessTokenExpiresAt')?.toString() ?? '',
    );
    if (expiresAt != null &&
        expiresAt <= DateTime.now().millisecondsSinceEpoch + 60000) {
      final refreshedToken = await refreshAccessToken();
      if (refreshedToken == null) {
        throw const AuthSessionException(
          'Your session has expired. Please sign in again.',
        );
      }
      return refreshedToken;
    }
    return token;
  }

  static Future<String?> refreshAccessToken() {
    return _refreshInProgress ??= _performRefresh().whenComplete(() {
      _refreshInProgress = null;
    });
  }

  static Future<String?> _performRefresh() async {
    final refreshToken = await _secureStorage.read(key: 'refreshToken');
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      await _endLocalSession();
      return null;
    }

    final client = http.Client();
    try {
      final response = await client
          .post(
            Uri.parse('${Config.path}auth/refresh.php'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(const Duration(seconds: 30));
      final body = _decodeMap(response.body);
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          body == null) {
        if (_isTerminalRefreshError(body?['error_code'])) {
          await _endLocalSession();
        }
        throw const AuthSessionException(
            'Unable to refresh your session. Please sign in again.');
      }

      if (!await saveTokens(body, requireRefreshToken: true)) {
        await _endLocalSession();
        throw const AuthSessionException(
            'The session refresh did not return the required tokens.');
      }
      final nextToken = accessToken;
      if (nextToken == null) {
        throw const AuthSessionException(
            'The session refresh did not return an access token.');
      }
      return nextToken;
    } finally {
      client.close();
    }
  }

  static Future<void> logout() async {
    final token = accessToken;
    final refreshToken = await _secureStorage.read(key: 'refreshToken');
    try {
      if (token != null) {
        final client = http.Client();
        try {
          await client
              .post(
                Uri.parse('${Config.path}auth/logout.php'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $token',
                },
                body: jsonEncode({
                  if (refreshToken != null) 'refresh_token': refreshToken,
                  'all_devices': false,
                }),
              )
              .timeout(const Duration(seconds: 15));
        } finally {
          client.close();
        }
      }
    } finally {
      await _endLocalSession();
    }
  }

  static Future<void> clear() async {
    await _storage.remove('accessToken');
    await _storage.remove('access_token');
    await _storage.remove('accessTokenExpiresAt');
    await _storage.remove('UserLogin');
    await _secureStorage.delete(key: 'refreshToken');
  }

  static Future<void> _endLocalSession() async {
    await clear();
    try {
      await FirebaseAuth.instance.signOut();
    } finally {
      await OneSignal.logout();
    }
  }

  static bool _isTerminalRefreshError(dynamic code) => const {
        'AUTH_REFRESH_INVALID',
        'AUTH_REFRESH_REUSED',
        'AUTH_REFRESH_EXPIRED',
        'AUTH_ACCOUNT_INACTIVE',
      }.contains(code?.toString());

  static int? _positiveInt(dynamic value) {
    final parsed = int.tryParse(value?.toString() ?? '');
    return parsed != null && parsed > 0 ? parsed : null;
  }

  static String? _stringValue(dynamic value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty || text == 'null' ? null : text;
  }

  static Map<String, dynamic>? _decodeMap(String body) {
    final decoded = jsonDecode(body);
    return decoded is Map<String, dynamic> ? decoded : null;
  }
}
