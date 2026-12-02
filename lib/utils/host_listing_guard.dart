import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/data_store.dart';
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
    if (kyc.overallStatus.value.toLowerCase() == 'approved') return true;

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
}
