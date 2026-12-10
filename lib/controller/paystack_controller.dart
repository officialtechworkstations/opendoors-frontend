import 'package:get/get.dart';
import 'package:opendoors/Api/auth_session.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/Api/payment_service.dart';

class PaystackController extends GetxController implements GetxService {
  bool checkoutActive = false;

  Future<Map<String, dynamic>> _request(
      Future<Map<String, dynamic>> Function(PaymentService) action) async {
    final service = PaymentService(
        token: await AuthSession.tokenForRequest() ??
            (getData.read('accessToken') ?? '').toString());
    try {
      return await action(service);
    } finally {
      service.close();
    }
  }

  Future<Map<String, dynamic>> initialize(
      {required String purpose, String? amount, String? resourceId}) async {
    final data = await _request((service) => service.initialize(
        purpose: purpose, amount: amount, resourceId: resourceId));
    final reference = data['reference']?.toString() ?? '';
    final url = Uri.tryParse(data['authorization_url']?.toString() ?? '');
    if (reference.isEmpty ||
        url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty) {
      throw const PaymentException(
          'Checkout could not be opened. Please try again.');
    }
    await getData.write(_pendingKey(purpose), reference);
    return data;
  }

  String _pendingKey(String purpose) =>
      'pendingPayment_${getData.read('UserLogin')?['id']}_$purpose';
  String? pendingReference(String purpose) =>
      getData.read<String>(_pendingKey(purpose));

  Future<Map<String, dynamic>> verify(
      {required String purpose, required String reference}) async {
    try {
      final result = await _request((service) => service.verify(reference));
      if (result['status'] == 'success' &&
          pendingReference(purpose) == reference) {
        await getData.remove(_pendingKey(purpose));
      }
      return result;
    } on PaymentException catch (error) {
      if (const {'PAYMENT_CANCELLED', 'PAYMENT_FAILED'}
              .contains(error.code) &&
          pendingReference(purpose) == reference) {
        await getData.remove(_pendingKey(purpose));
      }
      rethrow;
    }
  }
}
