// ignore_for_file: unused_element, unused_field, unnecessary_string_interpolations, unused_local_variable, prefer_interpolation_to_compose_strings, avoid_print, non_constant_identifier_names

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/controller/wallet_controller.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/utils/Colors.dart';
import 'package:opendoors/utils/Custom_widget.dart';
import 'package:opendoors/Api/api_http.dart' as http;
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class BookrealEstateController extends GetxController implements GetxService {
  WalletController walletController = Get.put(WalletController());

  int count = 1;

  DateTime selectedDate = DateTime.now();
  List<DateTime> selectedDates = [];
  String selectedDatees = '';
  String dateCount = '';

  String checkIn = '';
  String checkOut = '';

  String check_in = '';
  String check_out = '';

  String checkDateResult = "true";
  String checkDateMsg = "";

  String rangeCount = '';
  bool visible = false;
  bool chack = false;
  List days = [];

  int currentValue = 0;

// =======================
  final commissionRate = [
    {
      "amount": "2.50",
      "type": "percentage",
      "max_amount": "0.00",
      "range_from": "0.00",
      "range_to": "400000.00"
    },
    {
      "amount": "1.00",
      "type": "percentage",
      "max_amount": "0.00",
      "range_from": "400001.00",
      "range_to": "1000000.00"
    },
    {
      "amount": "0.50",
      "type": "percentage",
      "max_amount": "0.00",
      "range_from":
          "1000001.00", // Fixed: was 1000000.00, overlapped with previous range
      "range_to": "100000000.00"
    }
  ];

  Future<Map<String, dynamic>?> loadBookingQuote({
    required String propertyId,
    required int guests,
  }) async {
    quoteLoading = true;
    bookingQuote = null;
    update();
    try {
      final uri = Uri.parse('${Config.path}bookings/quote.php').replace(
        queryParameters: {
          'prop_id': propertyId,
          'check_in': check_in,
          'check_out': check_out,
          'guests': guests.toString(),
        },
      );
      final response = await http.get(uri);
      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded is! Map ||
          decoded['quote'] is! Map) {
        return null;
      }
      bookingQuote = Map<String, dynamic>.from(decoded['quote'] as Map);
      return bookingQuote;
    } finally {
      quoteLoading = false;
      update();
    }
  }

// ======================================
  double getOrderCommissionRate(double amount) => 10;

  double calculateTheOrderCommission(double amount) {
    final rate = getOrderCommissionRate(amount);

    // Convert percentage to decimal (2.50% = 0.025)
    final commissionAmount = (rate / 100) * amount;
    return commissionAmount;
  }
  // ======================================

  void onSelectionChanged(DateRangePickerSelectionChangedArgs args) {
    if (args.value is PickerDateRange) {
      days = [];
      bookingQuote = null;
      checkDateResult = "true";
      final startDate = args.value.startDate;
      final endDate = args.value.endDate;
      if (startDate == null || endDate == null || !endDate.isAfter(startDate)) {
        checkIn = '';
        checkOut = '';
        check_in = '';
        check_out = '';
        visible = false;
        bookingQuote = null;
        update();
        return;
      }
      checkIn = DateFormat('dd/MM/yyyy').format(startDate);
      // ignore: lines_longer_than_80_chars
      checkOut = DateFormat('dd/MM/yyyy').format(endDate);

      check_in = DateFormat('yyyy-MM-dd').format(startDate);
      check_out = DateFormat('yyyy-MM-dd').format(endDate);
      for (var date = startDate;
          date.isBefore(endDate);
          date = date.add(const Duration(days: 1))) {
        days.add(date);
      }
      visible = true;
      update();
    } else if (args.value is DateTime) {
      selectedDatees = args.value.toString();
      update();
    } else if (args.value is List<DateTime>) {
      dateCount = args.value.length.toString();
      update();
    } else {
      rangeCount = args.value.length.toString();
      update();
    }
  }

  cleanDate() {
    selectedDate = DateTime.now();
    selectedDates = [];
    selectedDatees = '';
    dateCount = '';
    checkIn = '';
    checkOut = '';
    check_in = '';
    check_out = '';
    rangeCount = '';
    days.clear();
    bookingQuote = null;
    visible = false;
    chack = false;
    count = 1;
    update();
  }

  bookingForSomeOne(bool? newbool) {
    chack = newbool ?? false;
    update();
  }

  changeValue(int value) {
    currentValue = value;
    update();
  }

  bool checkDate = true;
  Map<String, dynamic>? bookingQuote;
  bool quoteLoading = false;

  checkDateApi({String? pid}) async {
    checkDate = false;
    update();
    try {
      Map map = {
        "pro_id": pid,
        "check_in": check_in,
        "check_out": check_out,
      };
      Uri uri = Uri.parse(Config.path + Config.checDateApi);

      var response = await http.post(
        uri,
        body: jsonEncode(map),
      );

      print(" + + + + + + + + + + ${response.body}");

      if (response.statusCode == 200) {
        var result = jsonDecode(response.body);
        checkDateResult = result["Result"];
        checkDateMsg = result["ResponseMsg"];

        if (visible == true) {
          if (checkDateResult == "true") {
            if (chack == true) {
              checkDate = true;
              update();
              Get.toNamed(Routes.bookInformetionScreen);
            } else {
              checkDate = true;
              update();
              Get.toNamed(Routes.reviewSummaryScreen, arguments: {
                "copAmt": 0,
                "fname": "",
                "lname": "",
                "gender": "",
                "email": "",
                "mobile": "",
                "ccode": "",
                "country": "",
                "couponCode": "",
              });
            }
          } else {
            checkDate = true;
            update();
            Fluttertoast.showToast(
              msg: checkDateMsg,
              gravity: ToastGravity.BOTTOM,
              timeInSecForIosWeb: 1,
              backgroundColor: RedColor,
              textColor: Colors.white,
              fontSize: 14.0,
            );
          }
        } else {
          checkDate = true;
          update();
          showToastMessage("Please select date".tr);
        }
      }
      update();
    } catch (e) {
      checkDate = true;
      update();
      print(e.toString());
    }
  }

  Future bookApiData({
    String? pid,
    String? subtotal,
    String? total,
    String? totalDays,
    String? couAmt,
    String? wallAmt,
    String? transactionId,
    String? addNote,
    String? propPrice,
    String? bookFor,
    String? pMethodId,
    String? tex,
    String? fname,
    String? lname,
    String? gender,
    String? email,
    String? mobile,
    String? ccode,
    String? country,
    String? noGuest,
  }) async {
    try {
      final map = <String, dynamic>{
        'prop_id': pid,
        'check_in': check_in,
        'check_out': check_out,
        'noguest': noGuest,
        'total_day': totalDays,
        'book_for': bookFor,
        'add_note': addNote ?? '',
        'p_method_id': '6',
      };
      if (bookFor == 'other') {
        map.addAll({
          'fname': fname,
          'lname': lname,
          'gender': gender,
          'email': email,
          'mobile': mobile,
          'ccode': ccode,
          'country': country,
        });
      }

      final uri = Uri.parse('${Config.path}bookings/create.php');
      var response = await http.post(
        uri,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(map),
      );
      final result = jsonDecode(response.body);
      if (result is Map<String, dynamic>) {
        if (response.statusCode == 200 && result['Result'] == 'true') {
          showToastMessage(result['ResponseMsg']?.toString() ?? '');
          return result;
        }
        return result;
      }
      return {
        "Result": "false",
        "ResponseMsg":
            "Unable to reserve booking (HTTP ${response.statusCode}). Please try again."
      };
    } catch (e) {
      print(e.toString());
      return {
        "Result": "false",
        "ResponseMsg": "Unable to reserve booking. Please try again."
      };
    }
  }
}
