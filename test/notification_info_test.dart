import 'package:flutter_test/flutter_test.dart';
import 'package:opendoors/model/notification_info.dart';

void main() {
  test('resolves legacy booking reference from notification description', () {
    final notification = NotificationDatum.fromJson({
      'id': '82',
      'title': 'Booking Received!!',
      'description': 'New Booking #22 Has Been Received.',
    });

    expect(notification.isBookingNotification, isTrue);
    expect(notification.resolvedBookingId, '22');
  });

  test('prefers structured booking metadata when the API provides it', () {
    final notification = NotificationDatum.fromJson({
      'title': 'Reservation update',
      'notification_type': 'booking',
      'book_id': 41,
      'description': 'Booking status changed.',
    });

    expect(notification.isBookingNotification, isTrue);
    expect(notification.resolvedBookingId, '41');
  });
}
