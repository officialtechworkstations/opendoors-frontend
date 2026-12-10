// To parse this JSON data, do
//
//     final dashBoardInfo = dashBoardInfoFromJson(jsonString);

import 'dart:convert';

DashBoardInfo dashBoardInfoFromJson(String str) =>
    DashBoardInfo.fromJson(json.decode(str));

String dashBoardInfoToJson(DashBoardInfo data) => json.encode(data.toJson());

class DashBoardInfo {
  DashBoardInfo({
    required this.responseCode,
    required this.result,
    required this.responseMsg,
    required this.reportData,
    required this.isSubscribe,
    required this.memberData,
    required this.withdrawLimit,
    this.listingLimit,
    this.listingCount,
    this.canAddListing,
  });

  String responseCode;
  String result;
  String responseMsg;
  List<ReportDatum> reportData;
  int isSubscribe;
  List<MemberDatum> memberData;
  String withdrawLimit;
  int? listingLimit;
  int? listingCount;
  bool? canAddListing;

  factory DashBoardInfo.fromJson(Map<String, dynamic> json) => DashBoardInfo(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        responseMsg: json["ResponseMsg"],
        reportData: List<ReportDatum>.from(
            json["report_data"].map((x) => ReportDatum.fromJson(x))),
        isSubscribe: json["is_subscribe"],
        memberData: List<MemberDatum>.from(
            json["member_data"].map((x) => MemberDatum.fromJson(x))),
        withdrawLimit: json["withdraw_limit"],
        listingLimit: _optionalInt(json["listing_limit"]),
        listingCount: _optionalInt(json["listing_count"]),
        canAddListing: _optionalBool(json["can_add_listing"]),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "ResponseMsg": responseMsg,
        "report_data": List<dynamic>.from(reportData.map((x) => x.toJson())),
        "is_subscribe": isSubscribe,
        "member_data": List<dynamic>.from(memberData.map((x) => x.toJson())),
        "withdraw_limit": withdrawLimit,
        "listing_limit": listingLimit,
        "listing_count": listingCount,
        "can_add_listing": canAddListing,
      };

  static int? _optionalInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  static bool? _optionalBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return switch (value?.toString().toLowerCase()) {
      '1' || 'true' || 'yes' => true,
      '0' || 'false' || 'no' => false,
      _ => null,
    };
  }
}

class MemberDatum {
  MemberDatum({
    required this.title,
    required this.reportData,
  });

  String title;
  String reportData;

  factory MemberDatum.fromJson(Map<String, dynamic> json) => MemberDatum(
        title: json["title"],
        reportData: json["report_data"],
      );

  Map<String, dynamic> toJson() => {
        "title": title,
        "report_data": reportData,
      };
}

class ReportDatum {
  ReportDatum({
    required this.title,
    required this.reportData,
    required this.url,
  });

  String title;
  String reportData;
  String url;

  factory ReportDatum.fromJson(Map<String, dynamic> json) => ReportDatum(
        title: json["title"],
        reportData: json["report_data"].toString(),
        url: json["url"],
      );

  Map<String, dynamic> toJson() => {
        "title": title,
        "report_data": reportData,
        "url": url,
      };
}
