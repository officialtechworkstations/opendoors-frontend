// ignore_for_file: avoid_print, prefer_interpolation_to_compose_strings, prefer_typing_uninitialized_variables

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/controller/homepage_controller.dart';
import 'package:opendoors/model/wallet_info.dart';
import 'package:opendoors/utils/Custom_widget.dart';
import 'package:opendoors/Api/api_http.dart' as http;

class WalletController extends GetxController implements GetxService {
  HomePageController homePageController = Get.find();

  WalletInfo? walletInfo;
  bool isLoading = false;

  TextEditingController amount = TextEditingController();

  String results = "";
  String walletMsg = "";

  String rCode = "";
  String signupcredit = "";
  String refercredit = "";
  bool referralEnabled = false;
  int tex = 0;
  getWalletReportData() async {
    try {
      isLoading = false;

      Map map = {
        "uid": getData.read("UserLogin")["id"].toString(),
      };
      Uri uri = Uri.parse(Config.path + Config.walletReportApi);
      var response = await http.post(
        uri,
        body: jsonEncode(map),
      );
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        walletInfo = WalletInfo.fromJson(result);
      }
      isLoading = true;
      update();
    } catch (e) {
      print(e.toString());
    }
  }

  getWalletUpdateData() async {
    showToastMessage('Use PayStack checkout to top up your wallet.');
  }

  getReferData() async {
    try {
      isLoading = false;
      referralEnabled = false;
      rCode = "";
      signupcredit = "";
      refercredit = "";
      update();
      Map map = {
        "uid": getData.read("UserLogin")["id"].toString(),
      };
      Uri uri = Uri.parse(Config.path + Config.referDataGetApi);
      var response = await http.post(
        uri,
        body: jsonEncode(map),
      );
      print(response.body.toString());
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        referralEnabled = _asBool(result["referral_enabled"]);
        rCode = result["code"]?.toString() ?? "";
        signupcredit = result["signupcredit"]?.toString() ?? "";
        refercredit = result["refercredit"]?.toString() ?? "";
        tex = int.tryParse(result["tax"]?.toString() ?? "") ?? 0;
      }
      isLoading = true;
      update();
    } catch (e) {
      print(e.toString());
    }
  }

  bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return const {'1', 'true', 'yes'}
        .contains(value?.toString().toLowerCase());
  }

  addAmount({String? price}) {
    amount.text = price ?? "";
    update();
  }
}
