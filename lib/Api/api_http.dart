import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:opendoors/Api/auth_session.dart';
import 'package:opendoors/Api/config.dart';

export 'package:http/http.dart'
    hide delete, get, head, patch, post, put, read, readBytes;

final http.Client _client = http.Client();

Future<http.Response> get(
  Uri url, {
  Map<String, String>? headers,
}) =>
    _send('GET', url, headers: headers);

Future<http.Response> post(
  Uri url, {
  Map<String, String>? headers,
  Object? body,
  Encoding? encoding,
}) =>
    _send('POST', url, headers: headers, body: body, encoding: encoding);

Future<http.Response> put(
  Uri url, {
  Map<String, String>? headers,
  Object? body,
  Encoding? encoding,
}) =>
    _send('PUT', url, headers: headers, body: body, encoding: encoding);

Future<http.Response> patch(
  Uri url, {
  Map<String, String>? headers,
  Object? body,
  Encoding? encoding,
}) =>
    _send('PATCH', url, headers: headers, body: body, encoding: encoding);

Future<http.Response> delete(
  Uri url, {
  Map<String, String>? headers,
  Object? body,
  Encoding? encoding,
}) =>
    _send('DELETE', url, headers: headers, body: body, encoding: encoding);

Future<http.StreamedResponse> send(http.BaseRequest request) async {
  if (_isBackendApi(request.url)) {
    final token = await AuthSession.tokenForRequest();
    if (token != null) {
      request.headers.removeWhere(
        (key, _) => key.toLowerCase() == 'authorization',
      );
      request.headers['Authorization'] = 'Bearer $token';
    }
  }
  return _client.send(request);
}

Future<http.Response> _send(
  String method,
  Uri url, {
  Map<String, String>? headers,
  Object? body,
  Encoding? encoding,
}) async {
  final isBackendApi = _isBackendApi(url);
  final requestHeaders = <String, String>{...?headers};
  final token =
      isBackendApi ? await AuthSession.tokenForRequest() : null;
  if (token != null) {
    requestHeaders['Authorization'] = 'Bearer $token';
  }

  Future<http.Response> sendRequest() async {
    final request = http.Request(method, url)
      ..headers.addAll(requestHeaders)
      ..encoding = encoding ?? utf8;
    if (body is String) {
      request.body = body;
    } else if (body is List<int>) {
      request.bodyBytes = body;
    } else if (body is Map<String, String>) {
      request.bodyFields = body;
    } else if (body is Map) {
      request.bodyFields = body.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    } else if (body != null) {
      request.body = body.toString();
    }
    return http.Response.fromStream(await _client.send(request));
  }

  var response = await sendRequest();
  if (!isBackendApi ||
      response.statusCode != 401 ||
      !_requiresRefresh(response.body) ||
      token == null) {
    return response;
  }

  final refreshedToken = await AuthSession.refreshAccessToken();
  if (refreshedToken == null || refreshedToken == token) return response;
  requestHeaders['Authorization'] = 'Bearer $refreshedToken';
  response = await sendRequest();
  return response;
}

bool _isBackendApi(Uri url) =>
    url.origin == Uri.parse(Config.baseurl).origin &&
    url.path.startsWith('/user_api/');

bool _requiresRefresh(String responseBody) {
  try {
    final decoded = jsonDecode(responseBody);
    if (decoded is! Map) return false;
    return const {'AUTH_TOKEN_INVALID', 'AUTH_TOKEN_REVOKED'}
        .contains(decoded['error_code']?.toString());
  } on FormatException {
    return false;
  }
}
