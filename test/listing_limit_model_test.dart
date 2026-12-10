import 'package:flutter_test/flutter_test.dart';
import 'package:opendoors/model/add%20property%20model/dashboard_info.dart';

void main() {
  test('parses listing allowance fields from dashboard responses', () {
    final dashboard = DashBoardInfo.fromJson({
      'ResponseCode': '200',
      'Result': 'true',
      'ResponseMsg': 'Dashboard loaded.',
      'report_data': [],
      'is_subscribe': 0,
      'member_data': [],
      'withdraw_limit': '0',
      'listing_limit': '3',
      'listing_count': 3,
      'can_add_listing': false,
    });

    expect(dashboard.listingLimit, 3);
    expect(dashboard.listingCount, 3);
    expect(dashboard.canAddListing, isFalse);
  });
}
