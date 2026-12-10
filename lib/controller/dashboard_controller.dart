// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/model/add%20property%20model/dashboard_info.dart';
import 'package:opendoors/model/add%20property%20model/facility_info.dart';
import 'package:opendoors/model/add%20property%20model/protype_info.dart';
import 'package:opendoors/model/add%20property%20model/subdetails_info.dart';
import 'package:opendoors/Api/api_http.dart' as http;

class DashBoardController extends GetxController implements GetxService {
  DashBoardInfo? dashBoardInfo;
  ProTypeInfo? proTypeInfo;
  FacilityInfo? facilityInfo;
  SubDetailsInfo? subDetailsInfo;

  List<String> typeList = [];
  List<String> membershipData = [];

  String payOut = "";

  bool isLoading = false;
  bool isSubLoading = false;

  static const Set<String> _listingDependentReports = {
    'My Extra Images',
    'My Gallery Category',
    'My Gallery Images',
  };

  String reportLabel(ReportDatum report) {
    return switch (report.title) {
      'My Property' => 'My Listings',
      'My Extra Images' => 'Listing Extra Images',
      'My Gallery Category' => 'Listing Gallery Categories',
      'My Gallery Images' => 'Listing Gallery Images',
      'My Booking' => 'Bookings Received',
      'My Earning' => 'Completed Host Earnings',
      'My Enquiry' => 'Listing Enquiries',
      'Total Review' => 'Listing Reviews',
      'My Payout' => 'Host Payouts',
      _ => report.title,
    };
  }

  String reportValue(ReportDatum report) {
    final reports = dashBoardInfo?.reportData ?? const <ReportDatum>[];
    final propertyReport = reports.where(
      (item) => item.title == 'My Property',
    );
    final propertyCount = propertyReport.isEmpty
        ? 0
        : int.tryParse(propertyReport.first.reportData) ?? 0;
    if (propertyCount == 0 && _listingDependentReports.contains(report.title)) {
      return '0';
    }
    return report.reportData;
  }

  DashBoardController() {
    getDashBoardData();
    getPropartyTypeList();
    getFacilityList();
  }

  // Host deduction: 10% of accommodation only, never a guest surcharge.
  // The backend must enforce this at settlement; fees are excluded.
  double getOrderCommissionRate(double amount) => 10;

  double calculateTheOrderCommission(double amount) {
    final rate = getOrderCommissionRate(amount);

    // Apply the requested flat 10% rate.
    final commissionAmount = (rate / 100) * amount;
    return commissionAmount;
  }

  Future<void> getCommisionData() async {
    update();
  }

  // ======================================

  Future getDashBoardData() async {
    final user = getData.read("UserLogin");
    if (user is! Map || user["id"] == null) return;

    try {
      isLoading = false;
      update();
      Map map = {
        "uid": user["id"],
      };
      Uri uri = Uri.parse(Config.path + Config.dashboardApi);
      print(" SD:JSLDJSLJLSJDLSJDLSJDLSJDLSJDSLJDSLDJ");
      var response = await http.post(
        uri,
        body: jsonEncode(map),
      );
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        print(result.toString());
        membershipData = [];
        for (var element in result["member_data"]) {
          membershipData.add(element["report_data"].toString());
          print("?????????????????????????? ${result["member_data"]}");
        }
        for (var element in result["report_data"]) {
          if (element["title"] == "My Earning") {
            payOut = element["report_data"].toString();
          }
        }
        Future.delayed(
          const Duration(seconds: 3),
        ).then(
          (value) {
            isLoading = true;
            update();
          },
        );
        dashBoardInfo = DashBoardInfo.fromJson(result);
        // Read the same data as the enquiry page, avoiding a stale report count.
        try {
          final enquiryResponse = await http
              .post(
                Uri.parse(Config.path + Config.enquiryListApi),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({'uid': user['id']}),
              )
              .timeout(const Duration(seconds: 15));
          if (enquiryResponse.statusCode == 200) {
            final data = jsonDecode(enquiryResponse.body);
            if (data['EnquiryData'] is List) {
              for (final report in dashBoardInfo!.reportData) {
                if (report.title == 'My Enquiry') {
                  report.reportData =
                      (data['EnquiryData'] as List).length.toString();
                }
              }
            }
          }
        } catch (_) {
          // Keep the server report if the enquiry list is unavailable.
        }
        update();
        print("USEWRLOGIN OR NOT > <> <> <> <> <> <> <> <> <> $dashBoardInfo");
      }
    } catch (e) {
      isLoading = true;
      update();
      print(e.toString());
    }
  }

  getPropartyTypeList() async {
    try {
      isLoading = false;
      update();
      Uri uri = Uri.parse(Config.path + Config.propertyType);
      var response = await http.post(uri);
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        for (var element in result["typelist"]) {
          typeList.add(element["title"]);
        }
        proTypeInfo = ProTypeInfo.fromJson(result);
      }
      isLoading = true;
      update();
    } catch (e) {
      print(e.toString());
    }
  }

  getFacilityList() async {
    try {
      isLoading = false;
      update();
      Uri uri = Uri.parse(Config.path + Config.facilityList);
      var response = await http.post(uri);
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        facilityInfo = FacilityInfo.fromJson(result);
        final seen = <String>{};
        facilityInfo!.facilitylist =
            facilityInfo!.facilitylist?.where((facility) {
          final key = (facility.title ?? '')
              .trim()
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]'), '');
          return key.isNotEmpty && seen.add(key);
        }).toList();
      }
      isLoading = true;
      update();
    } catch (e) {
      print(e.toString());
    }
  }

  getSubScribeDetails() async {
    final user = getData.read("UserLogin");
    if (user is! Map || user["id"] == null) return;

    try {
      Map map = {
        "uid": user["id"],
      };
      Uri uri = Uri.parse(Config.path + Config.subScribeDetails);
      var response = await http.post(
        uri,
        body: jsonEncode(map),
      );
      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        subDetailsInfo = SubDetailsInfo.fromJson(result);
      }
      isSubLoading = true;
      update();
    } catch (e) {
      print(e.toString());
    }
  }
}
