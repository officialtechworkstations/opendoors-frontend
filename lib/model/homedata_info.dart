// To parse this JSON data, do
//
//     final homeDatatInfo = homeDatatInfoFromJson(jsonString);

import 'dart:convert';

import 'package:opendoors/Api/config.dart';

HomeDatatInfo homeDatatInfoFromJson(String str) =>
    HomeDatatInfo.fromJson(json.decode(str));

String homeDatatInfoToJson(HomeDatatInfo data) => json.encode(data.toJson());

class HomeDatatInfo {
  String? responseCode;
  String? result;
  String? responseMsg;
  HomeData? homeData;

  HomeDatatInfo({
    this.responseCode,
    this.result,
    this.responseMsg,
    this.homeData,
  });

  factory HomeDatatInfo.fromJson(Map<String, dynamic> json) => HomeDatatInfo(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        responseMsg: json["ResponseMsg"],
        homeData: json["HomeData"] == null
            ? null
            : HomeData.fromJson(json["HomeData"]),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "ResponseMsg": responseMsg,
        "HomeData": homeData?.toJson(),
      };
}

class HomeData {
  List<Catlist>? catlist;
  String? currency;
  String? wallet;
  List<Property>? featuredProperty;
  List<Property>? cateWiseProperty;
  String? showAddProperty;
  String? homeHeroImage;

  HomeData({
    this.catlist,
    this.currency,
    this.wallet,
    this.featuredProperty,
    this.cateWiseProperty,
    this.showAddProperty,
    this.homeHeroImage,
  });

  factory HomeData.fromJson(Map<String, dynamic> json) => HomeData(
        catlist: json["Catlist"] == null
            ? []
            : List<Catlist>.from(
                json["Catlist"]!.map((x) => Catlist.fromJson(x))),
        currency: json["currency"],
        wallet: json["wallet"],
        featuredProperty: json["Featured_Property"] == null
            ? []
            : List<Property>.from(
                json["Featured_Property"]!.map((x) => Property.fromJson(x))),
        cateWiseProperty: json["cate_wise_property"] == null
            ? []
            : List<Property>.from(
                json["cate_wise_property"]!.map((x) => Property.fromJson(x))),
        showAddProperty: json["show_add_property"],
        homeHeroImage: json["home_hero_image"] is String
            ? json["home_hero_image"] as String
            : null,
      );

  /// Admin media may be an absolute URL or a path relative to the API host.
  String? get homeHeroImageUrl {
    final value = homeHeroImage?.trim();
    if (value == null || value.isEmpty || value.toLowerCase() == 'null') {
      return null;
    }
    final uri = Uri.tryParse(value);
    if (uri == null) {
      return null;
    }
    final resolved = Uri.parse(Config.imageUrl).resolveUri(uri);
    if ((resolved.scheme != 'https' && resolved.scheme != 'http') ||
        resolved.host.isEmpty ||
        resolved.userInfo.isNotEmpty) {
      return null;
    }
    return resolved.toString();
  }

  Map<String, dynamic> toJson() => {
        "Catlist": catlist == null
            ? []
            : List<dynamic>.from(catlist!.map((x) => x.toJson())),
        "currency": currency,
        "wallet": wallet,
        "Featured_Property": featuredProperty == null
            ? []
            : List<dynamic>.from(featuredProperty!.map((x) => x.toJson())),
        "cate_wise_property": cateWiseProperty == null
            ? []
            : List<dynamic>.from(cateWiseProperty!.map((x) => x.toJson())),
        "show_add_property": showAddProperty,
        "home_hero_image": homeHeroImage,
      };
}

class Property {
  String? id;
  String? title;
  String? buyorrent;
  String? latitude;
  String? longtitude;
  String? plimit;
  String? rate;
  String? city;
  String? propertyType;
  String? beds;
  String? bathroom;
  String? sqrft;
  String? image;
  String? price;
  int? isFavourite;

  Property({
    this.id,
    this.title,
    this.buyorrent,
    this.latitude,
    this.longtitude,
    this.plimit,
    this.rate,
    this.city,
    this.propertyType,
    this.beds,
    this.bathroom,
    this.sqrft,
    this.image,
    this.price,
    this.isFavourite,
  });

  factory Property.fromJson(Map<String, dynamic> json) => Property(
        id: json["id"],
        title: json["title"],
        buyorrent: json["buyorrent"],
        latitude: json["latitude"],
        longtitude: json["longtitude"],
        plimit: json["plimit"],
        rate: json["rate"],
        city: json["city"],
        propertyType: json["property_type"],
        beds: json["beds"],
        bathroom: json["bathroom"],
        sqrft: json["sqrft"],
        image: json["image"],
        price: json["price"],
        isFavourite: json["IS_FAVOURITE"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "buyorrent": buyorrent,
        "latitude": latitude,
        "longtitude": longtitude,
        "plimit": plimit,
        "rate": rate,
        "city": city,
        "property_type": propertyType,
        "beds": beds,
        "bathroom": bathroom,
        "sqrft": sqrft,
        "image": image,
        "price": price,
        "IS_FAVOURITE": isFavourite,
      };
}

class Catlist {
  String? id;
  String? title;
  String? img;
  String? status;

  Catlist({
    this.id,
    this.title,
    this.img,
    this.status,
  });

  factory Catlist.fromJson(Map<String, dynamic> json) => Catlist(
        id: json["id"],
        title: json["title"],
        img: json["img"],
        status: json["status"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "img": img,
        "status": status,
      };
}
