// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/model/add%20property%20model/earning_info.dart';
import 'package:opendoors/Api/api_http.dart' as http;

class MyEarningController extends GetxController implements GetxService {
  EarningInfo? earningInfo;
  bool isLoading = false;
  MyEarningController() {
    getEarningsData();
  }
  Future getEarningsData() async {
    try {
      isLoading = false;
      Map map = {
        "uid": getData.read("UserLogin")["id"].toString(),
        "status": "completed",
      };
      Uri uri = Uri.parse(Config.path + Config.proBookStatusWise);
      print(map.toString());
      var response = await http.post(
        uri,
        body: jsonEncode(map),
      );
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        print(result.toString());
        earningInfo = EarningInfo.fromJson(result);
      }
      isLoading = true;
      update();
    } catch (e) {
      print(e.toString());
    }
  }
}
