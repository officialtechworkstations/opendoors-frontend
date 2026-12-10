import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:opendoors/Api/payment_service.dart';

void main() {
  test('package payment uses authenticated resource ID without client pricing',
      () async {
    final service = PaymentService(
        token: 'test-session',
        client: MockClient((request) async {
          expect(request.url.path, '/paystack/initialize.php');
          expect(request.headers['Authorization'], 'Bearer test-session');
          expect(
              request.headers['Content-Type'], startsWith('application/json'));
          expect(jsonDecode(request.body),
              {'purpose': 'package', 'resource_id': 123});
          return http.Response(
              '{"success":true,"reference":"OD-123","authorization_url":"https://checkout.paystack.com/test"}',
              200);
        }));
    final result = await service.initialize(
        purpose: 'package', resourceId: '123', amount: '99999');
    expect(result['reference'], 'OD-123');
  });

  test('wallet amounts are whole naira strings', () async {
    final service = PaymentService(
        token: 'test-session',
        client: MockClient((request) async {
          expect(jsonDecode(request.body),
              {'purpose': 'wallet', 'amount': '500'});
          return http.Response('{"success":true}', 200);
        }));
    await service.initialize(purpose: 'wallet', amount: '500');
  });

  test('invalid amounts and booking IDs never send a charge request',
      () async {
    final service = PaymentService(
        token: 'test-session',
        client: MockClient((_) async {
          fail('Invalid input must not initiate payment');
        }));
    for (final amount in ['0', '-5', 'NaN', '500.001', '1e3', '']) {
      await expectLater(service.initialize(purpose: 'wallet', amount: amount),
          throwsA(isA<PaymentException>()));
    }
    await expectLater(
        service.initialize(purpose: 'booking', resourceId: '0'),
        throwsA(isA<PaymentException>()));
  });

  test('booking initialization sends only its resource ID', () async {
    final service = PaymentService(
        token: 'test-session',
        client: MockClient((request) async {
          expect(jsonDecode(request.body),
              {'purpose': 'booking', 'resource_id': 9208});
          return http.Response('{"success":true}', 200);
        }));
    await service.initialize(purpose: 'booking', resourceId: '9208');
  });

  test('verification returns pending state without marking payment complete',
      () async {
    final service = PaymentService(
        token: 'test-session',
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/paystack/verify.php');
          expect(jsonDecode(request.body), {'reference': 'OD-PENDING'});
          return http.Response('{"success":true,"status":"pending"}', 200);
        }));
    expect((await service.verify('OD-PENDING'))['status'], 'pending');
  });

  test('server errors are parsed even on non-2xx responses', () async {
    final service = PaymentService(
        token: 'test-session',
        client: MockClient((_) async => http.Response(
            '{"success":false,"message":"Payment has not settled."}', 409)));
    await expectLater(
        service.verify('OD-PENDING'),
        throwsA(isA<PaymentException>()
            .having((e) => e.message, 'message', 'Payment has not settled.')));
  });

  test('only server-confirmed success completes verification', () async {
    final service = PaymentService(
        token: 'test-session',
        client: MockClient((_) async => http.Response(
            '{"success":true,"status":"success","transaction_id":"123","amount":50000,"currency":"NGN"}',
            200)));
    expect((await service.verify('OD-123'))['transaction_id'], '123');
  });

  test('missing session and malformed responses fail safely', () async {
    final client =
        MockClient((_) async => http.Response('<html>Unavailable</html>', 503));
    await expectLater(
        PaymentService(token: '', client: client).verify('OD-123'),
        throwsA(isA<PaymentException>()));
    await expectLater(
        PaymentService(token: 'test', client: client).verify('OD-123'),
        throwsA(isA<PaymentException>()));
  });
}
