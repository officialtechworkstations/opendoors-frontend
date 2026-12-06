import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:opendoors/Api/config.dart';

class PaymentException implements Exception {
  const PaymentException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Only the authenticated backend can price and fulfill payments.
class PaymentService {
  PaymentService({required this.token, http.Client? client})
      : _client = client ?? http.Client();
  final String token;
  final http.Client _client;

  void close() => _client.close();

  Future<Map<String, dynamic>> _post(
      String endpoint, Map<String, dynamic> body) async {
    if (token.trim().isEmpty) {
      throw const PaymentException('Please sign in again to make a payment.');
    }
    final response = await _client
        .post(
          Uri.parse('${Config.baseurl}paystack/$endpoint.php'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token'
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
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
      throw PaymentException(data['message'] is String
          ? data['message'] as String
          : 'The payment could not be verified. Please try again.');
    }
    return data;
  }

  Future<Map<String, dynamic>> initialize(
      {required String purpose, String? amount, String? resourceId}) async {
    final body = <String, dynamic>{'purpose': purpose};
    if (purpose == 'wallet') {
      if (amount == null ||
          !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(amount) ||
          (double.tryParse(amount) ?? 0) <= 0) {
        throw const PaymentException(
            'Enter a positive amount with at most two decimal places.');
      }
      body['amount'] = amount;
    } else if (purpose == 'package') {
      final id = int.tryParse(resourceId ?? '');
      if (id == null || id <= 0)
        throw const PaymentException('Please select a subscription plan.');
      body['resource_id'] = id;
    } else {
      throw const PaymentException(
          'Booking checkout is temporarily unavailable.');
    }
    return _post('initialize', body);
  }

  Future<Map<String, dynamic>> verify(String reference) async {
    final result = await _post('verify', {'reference': reference});
    if (result['status'] != 'success') {
      throw const PaymentException(
          'Payment is pending. Please retry verification.');
    }
    return result;
  }
}
