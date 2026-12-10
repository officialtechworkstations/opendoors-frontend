import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/controller/dashboard_controller.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/screen/kyc/kyc_upload.dart';
import 'package:opendoors/screen/kyc/widget2/kyc_controller.dart';

class HostListingGuard {
  static Future<bool> canAddProperty() async {
    final user = getData.read('UserLogin');
    if (user is! Map) {
      Get.toNamed(Routes.login);
      return false;
    }

    final requiredValues = [
      user['name'],
      user['email'],
      user['mobile'],
      user['pro_pic'],
    ];
    final profileIncomplete = requiredValues.any((value) {
      final text = value?.toString().trim().toLowerCase() ?? '';
      return text.isEmpty || text == 'null';
    });
    if (profileIncomplete) {
      await Get.dialog<void>(
        AlertDialog(
          title: const Text('Complete your host profile'),
          content: const Text(
            'Add your name, email, phone number, and profile photo before listing a property.',
          ),
          actions: [
            TextButton(onPressed: Get.back, child: const Text('Not now')),
            FilledButton(
              onPressed: () {
                Get.back();
                Get.toNamed(Routes.viewProfileScreen);
              },
              child: const Text('Complete profile'),
            ),
          ],
        ),
      );
      return false;
    }

    final kyc = Get.find<KYC2Controller>();
    await kyc.fetchMyDocuments();
    if (kyc.overallStatus.value.toLowerCase() == 'approved') {
      return _checkListingLimit();
    }

    await Get.dialog<void>(
      AlertDialog(
        title: const Text('Verify your host account'),
        content: const Text(
          'Upload the required identification photos and complete KYC before listing a property.',
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Not now')),
          FilledButton(
            onPressed: () {
              Get.back();
              Get.to(
                () => KYCAuthScreen(
                  showSkipOption: false,
                  userId: int.tryParse(user['id'].toString()) ?? 0,
                ),
              );
            },
            child: const Text('Start verification'),
          ),
        ],
      ),
    );
    return false;
  }

  static Future<bool> _checkListingLimit() async {
    final dashboard = Get.find<DashBoardController>();
    await dashboard.getDashBoardData();
    if (dashboard.dashBoardInfo == null) {
      Get.snackbar('Listings',
          'Unable to check your listing allowance. Please try again.');
      return false;
    }
    final dashboardInfo = dashboard.dashBoardInfo!;
    if (dashboardInfo.canAddListing != null) {
      if (dashboardInfo.canAddListing!) return true;
    } else if (dashboardInfo.isSubscribe == 1) {
      return true;
    }
    final listingCount = dashboardInfo.listingCount;
    final listingLimit = dashboardInfo.listingLimit;
    if (dashboardInfo.canAddListing == null &&
        listingCount != null &&
        listingLimit != null &&
        listingCount < listingLimit) {
      return true;
    }
    if (dashboardInfo.canAddListing == null &&
        (listingCount == null || listingLimit == null)) {
      Get.snackbar(
        'Listings',
        'Unable to confirm your listing allowance. Please try again.',
      );
      return false;
    }
    await showListingLimitReached();
    return false;
  }

  static Future<void> showListingLimitReached() async {
    await Get.dialog<void>(AlertDialog(
      title: const Text('Free listing limit reached'),
      content: const Text('Your current plan has reached its listing limit. '
          'Subscribe to add more properties.'),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Not now')),
        FilledButton(
            onPressed: () {
              Get.back();
              Get.toNamed(Routes.subscribeScreen);
            },
            child: const Text('View plans')),
      ],
    ));
  }
}
