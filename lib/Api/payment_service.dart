import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:opendoors/Api/auth_session.dart';
import 'package:opendoors/Api/config.dart';

class PaymentException implements Exception {
  const PaymentException(this.message, {this.code, this.statusCode});
  final String message;
  final String? code;
  final int? statusCode;
  @override
  String toString() => message;
}

/// Only the authenticated backend can price and fulfill payments.
class PaymentService {
  PaymentService({required this.token, http.Client? client})
      : _client = client ?? http.Client();
  final String token;
  String get _currentToken => _rotatedToken ?? token;
  String? _rotatedToken;
  final http.Client _client;

  void close() => _client.close();

  Future<Map<String, dynamic>> _post(
      String endpoint, Map<String, dynamic> body) async {
    if (token.trim().isEmpty) {
      throw const PaymentException('Please sign in again to make a payment.');
    }
    final uri = Uri.parse('${Config.baseurl}paystack/$endpoint.php');
    Future<http.Response> send(String bearer) => _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $bearer'
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    var response = await send(_currentToken);
    if (response.statusCode == 401 &&
        _hasRefreshableAuthError(response.body)) {
      final refreshedToken = await AuthSession.refreshAccessToken();
      if (refreshedToken != null && refreshedToken != _currentToken) {
        _rotatedToken = refreshedToken;
        response = await send(refreshedToken);
      }
    }
    Map<String, dynamic> data;
    try {
      data = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw const PaymentException(
          'The payment service is unavailable. Please try again.');
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['success'] != true) {
      throw PaymentException(
        data['message'] is String
            ? data['message'] as String
            : 'The payment could not be verified. Please try again.',
        code: data['code']?.toString(),
        statusCode: response.statusCode,
      );
    }
    return data;
  }

  bool _hasRefreshableAuthError(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      return decoded is Map &&
          const {'AUTH_TOKEN_INVALID', 'AUTH_TOKEN_REVOKED'}
              .contains(decoded['error_code']?.toString());
    } on FormatException {
      return false;
    }
  }

  Future<Map<String, dynamic>> initialize(
      {required String purpose, String? amount, String? resourceId}) async {
    final body = <String, dynamic>{'purpose': purpose};
    if (purpose == 'wallet') {
      if (amount == null ||
          !RegExp(r'^\d+$').hasMatch(amount) ||
          (double.tryParse(amount) ?? 0) <= 0) {
        throw const PaymentException(
            'Enter a positive whole-naira amount.');
      }
      body['amount'] = amount;
    } else if (purpose == 'package') {
      final id = int.tryParse(resourceId ?? '');
      if (id == null || id <= 0) {
        throw const PaymentException('Please select a subscription plan.');
      }
      body['resource_id'] = id;
    } else if (purpose == 'booking') {
      final id = int.tryParse(resourceId ?? '');
      if (id == null || id <= 0) {
        throw const PaymentException('Please select a valid booking.');
      }
      body['resource_id'] = id;
    } else {
      throw const PaymentException(
          'Booking checkout is temporarily unavailable.');
    }
    return _post('initialize', body);
  }

  Future<Map<String, dynamic>> verify(String reference) async {
    final result = await _post('verify', {'reference': reference});
    if (result['status'] != 'success' && result['status'] != 'pending') {
      throw PaymentException(
        result['message']?.toString() ??
            'The payment could not be verified. Please try again.',
        code: result['code']?.toString(),
      );
    }
    return result;
  }
}
