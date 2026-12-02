// To parse this JSON data, do
//
//     final notificationInfo = notificationInfoFromJson(jsonString);

import 'dart:convert';

NotificationInfo notificationInfoFromJson(String str) =>
    NotificationInfo.fromJson(json.decode(str));

String notificationInfoToJson(NotificationInfo data) =>
    json.encode(data.toJson());

class NotificationInfo {
  List<NotificationDatum>? notificationData;
  String? responseCode;
  String? result;
  String? responseMsg;

  NotificationInfo({
    this.notificationData,
    this.responseCode,
    this.result,
    this.responseMsg,
  });

  factory NotificationInfo.fromJson(Map<String, dynamic> json) =>
      NotificationInfo(
        notificationData: json["NotificationData"] == null
            ? []
            : List<NotificationDatum>.from(json["NotificationData"]!
                .map((x) => NotificationDatum.fromJson(x))),
        responseCode: json["ResponseCode"],
        result: json["Result"],
        responseMsg: json["ResponseMsg"],
      );

  Map<String, dynamic> toJson() => {
        "NotificationData": notificationData == null
            ? []
            : List<dynamic>.from(notificationData!.map((x) => x.toJson())),
        "ResponseCode": responseCode,
        "Result": result,
        "ResponseMsg": responseMsg,
      };
}

class NotificationDatum {
  String? id;
  String? uid;
  DateTime? datetime;
  String? title;
  String? description;
  String? type;
  String? bookingId;

  NotificationDatum({
    this.id,
    this.uid,
    this.datetime,
    this.title,
    this.description,
    this.type,
    this.bookingId,
  });

  bool get isBookingNotification {
    final normalizedType = type?.trim().toLowerCase();
    final normalizedTitle = title?.trim().toLowerCase() ?? '';
    return normalizedType == 'booking' || normalizedTitle.contains('booking');
  }

  String? get resolvedBookingId {
    final explicitId = bookingId?.trim();
    if (explicitId?.isNotEmpty == true) return explicitId;
    final match = RegExp(r'booking\s*#?\s*(\d+)', caseSensitive: false)
        .firstMatch(description ?? '');
    return match?.group(1);
  }

  factory NotificationDatum.fromJson(Map<String, dynamic> json) =>
      NotificationDatum(
        id: json["id"],
        uid: json["uid"],
        datetime:
            json["datetime"] == null ? null : DateTime.parse(json["datetime"]),
        title: json["title"],
        description: json["description"],
        type: (json["type"] ?? json["notification_type"])?.toString(),
        bookingId: (json["booking_id"] ?? json["book_id"])?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "uid": uid,
        "datetime": datetime?.toIso8601String(),
        "title": title,
        "description": description,
        "type": type,
        "booking_id": bookingId,
      };
}
