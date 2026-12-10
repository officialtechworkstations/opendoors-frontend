// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:get/get.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/controller/dashboard_controller.dart';
import 'package:opendoors/model/add%20property%20model/subscribe_info.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/utils/Custom_widget.dart';
import 'package:opendoors/Api/api_http.dart' as http;

class SubscribeController extends GetxController implements GetxService {
  DashBoardController dashBoardController = Get.find();
  SubscribeInfo? subscribeInfo;
  bool isLoading = true;

  int? currentIndex;
  String price = "";
  String planId = "";

  changeSubscribe(int index) {
    currentIndex = index;
    update();
  }

  void selectDefaultPlan() {
    final plans = subscribeInfo?.packageData;
    if (currentIndex != null || plans == null || plans.isEmpty) return;
    final preferredIndex = plans.indexWhere(
      (plan) => double.tryParse(plan.price ?? '') == 20000,
    );
    final index = preferredIndex >= 0 ? preferredIndex : 0;
    currentIndex = index;
    price = plans[index].price ?? '';
    planId = plans[index].id ?? '';
    update();
  }

  getSubscribeDetailsList() async {
    isLoading = false;
    update();
    try {
      Map map = {
        "uid": getData.read("UserLogin")["id"],
      };
      Uri uri = Uri.parse(Config.path + Config.subScribeList);
      var response = await http.post(
        uri,
        body: jsonEncode(map),
      );
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        if (result["is_subscribe"] == 0) {
          Get.offAndToNamed(Routes.subscribeScreen);
          isLoading = true;
          update();
        } else {
          Get.offAndToNamed(Routes.membershipScreen);
          isLoading = true;
          update();
        }
        subscribeInfo = SubscribeInfo.fromJson(result);
      }
    } catch (e) {
      isLoading = true;
      update();
      print(e.toString());
    }
  }

  bool isPlanLoading = false;
  packagePurchaseApi({String? otid, String? pName, String? walAmt}) async {
    isPlanLoading = false;
    update();
    showToastMessage('Use PayStack checkout to activate a subscription.');
  }
}
