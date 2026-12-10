// ignore_for_file: prefer_const_constructors, prefer_typing_uninitialized_variables, sort_child_properties_last, prefer_const_literals_to_create_immutables, unnecessary_brace_in_string_interps, unnecessary_string_interpolations, unused_local_variable, no_leading_underscores_for_local_identifiers, avoid_print, prefer_interpolation_to_compose_strings, unrelated_type_equality_checks, use_build_context_synchronously
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:badges/badges.dart' as bg;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/controller/homepage_controller.dart';
import 'package:opendoors/controller/dashboard_controller.dart';
import 'package:opendoors/controller/booking_controller.dart';
import 'package:opendoors/controller/bookingdetails_controller.dart';
import 'package:opendoors/controller/enquiry_controller.dart';
import 'package:opendoors/controller/property_filter_controller.dart';
import 'package:opendoors/controller/search_controller.dart';
import 'package:opendoors/controller/signup_controller.dart';
import 'package:opendoors/firebase/chat_screen.dart';
import 'package:opendoors/firebase/chats_list.dart';
import 'package:opendoors/model/fontfamily_model.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/screen/favorite_screen.dart';
import 'package:opendoors/utils/Colors.dart';
import 'package:opendoors/utils/Custom_widget.dart';
import 'package:opendoors/utils/Dark_lightmode.dart';
import 'package:opendoors/Api/api_http.dart' as http;
import 'package:opendoors/utils/formaters.dart';
import 'package:opendoors/utils/lagos_locations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:opendoors/utils/fast_spinner.dart';

var lat;
var long;
var first;
var currency;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomePageController homePageController = Get.find();
  DashBoardController dashBoardController = Get.find();
  SignUpController signUpController = Get.find();
  final SearchFilterController filterController =
      Get.put(SearchFilterController());
  bool isLoding = false;
  Position? currentLocation;
  String fevId = "";

  String userName = "";
  String? base64Image;

  String? networkimage;

  List facilities = [
    "assets/images/beds.svg",
    "assets/images/bath.svg",
    "assets/images/sqft.svg",
  ];

  @override
  void initState() {
    homePageController.getHomeDataApi(countryId: getData.read("countryId"));
    homePageController.getCatWiseData(
        countryId: getData.read("countryId"), cId: "0");
    filterController.getAmenity(countryId: getData.read("countryId"));
    getdarkmodepreviousstate();
    if (getData.read("UserLogin") != null) {
      isUserOnlie(getData.read("UserLogin")["id"], false);
    }

    lat == null || long == null ? getUserLocation() : getUserLocation1();
    super.initState();
    getData.read("UserLogin") != null
        ? setState(() {
            userName = getData.read("UserLogin")["name"] ?? "";
            networkimage = getData.read("UserLogin")["pro_pic"] ?? "";
            getData.read("UserLogin")["pro_pic"] != "null"
                ? setState(() {
                    networkimageconvert();
                  })
                : const SizedBox();
          })
        : null;
  }

  networkimageconvert() {
    (() async {
      try {
        http.Response response = await http
            .get(Uri.parse(Config.imageUrl + networkimage.toString()));

        if (mounted && response.statusCode == 200) {
          setState(() {
            base64Image = const Base64Encoder().convert(response.bodyBytes);
          });
        }
      } catch (error) {
        debugPrint('Unable to load profile image: $error');
      }
    })();
  }

  Future<Position> locateUser() async {
    return Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
  }

  Future getUserLocation() async {
    try {
      var currentLocation = await locateUser();
      debugPrint('location: ${currentLocation.latitude}');
      lat = currentLocation.latitude;
      long = currentLocation.longitude;

      List<Placemark> addresses = await placemarkFromCoordinates(
          currentLocation.latitude, currentLocation.longitude);
      if (!mounted) return;
      setState(() {
        if (getData.read("homeCall") == true) {
          homePageController.getHomeDataApi(
            countryId: getData.read("countryId"),
          );
          save("homeCall", false);
        }
        if (addresses.isNotEmpty) {
          first = addresses.first.name;
        }
      });
    } catch (error) {
      debugPrint('Unable to determine user location: $error');
      lat = 0.0;
      long = 0.0;
    }
  }

  Future getUserLocation1() async {
    try {
      isLoding = true;
      setState(() {});
      var currentLocation = await locateUser();
      debugPrint('location: ${currentLocation.latitude}');
    } catch (error) {
      debugPrint('Unable to refresh user location: $error');
    }
  }

  late ColorNotifire notifire;

  getdarkmodepreviousstate() async {
    final prefs = await SharedPreferences.getInstance();
    bool? previusstate = prefs.getBool("setIsDark");
    if (previusstate == null) {
      notifire.setIsDark = false;
    } else {
      notifire.setIsDark = previusstate;
    }
  }

  @override
  Widget build(BuildContext context) {
    notifire = Provider.of<ColorNotifire>(context, listen: true);
    return WillPopScope(
      onWillPop: () => exit(0),
      child: Scaffold(
        backgroundColor: notifire.getbgcolor,
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(70),
          child: AppBar(
            toolbarHeight: 100,
            automaticallyImplyLeading: false,
            backgroundColor: notifire.getbgcolor,
            elevation: 0,
            title: Row(
              children: [
                getData.read("UserLogin") != null && networkimage != ""
                    ? InkWell(
                        onTap: () {
                          log("${Config.imageUrl}${networkimage ?? ""}");
                        },
                        child: Container(
                          height: 50,
                          width: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            image: DecorationImage(
                              image: NetworkImage(
                                  "${Config.imageUrl}${networkimage ?? ""}"),
                              fit: BoxFit.fill,
                            ),
                          ),
                        ),
                      )
                    : InkWell(
                        onTap: () {},
                        child: Container(
                          height: 50,
                          width: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            image: DecorationImage(
                              image: AssetImage(
                                  "assets/images/profile-default.png"),
                              fit: BoxFit.fill,
                            ),
                          ),
                        ),
                      ),
                SizedBox(
                  width: 10,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Hello Welcome 👋".tr,
                      style: TextStyle(
                        color: Color(0xFF757575),
                        fontFamily: FontFamily.gilroyMedium,
                        fontSize: 14,
                      ),
                    ),
                    userName != ""
                        ? Text(
                            userName,
                            style: TextStyle(
                              color: notifire.getwhiteblackcolor,
                              fontFamily: FontFamily.gilroyBold,
                              fontSize: 18,
                            ),
                          )
                        : Text(
                            "User".tr,
                            style: TextStyle(
                              color: notifire.getwhiteblackcolor,
                              fontFamily: FontFamily.gilroyBold,
                              fontSize: 18,
                            ),
                          ),
                  ],
                )
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    if (getData.read("UserLogin") != null) {
                      Get.to(() => FavoriteScreen());
                    } else {
                      Get.toNamed(Routes.login);
                    }
                  },
                  child: Center(
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: notifire.getblackwhitecolor,
                      child: Icon(
                        Icons.favorite_border,
                        size: 25,
                        color: notifire.getwhiteblackcolor,
                      ),
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  if (getData.read("UserLogin") != null) {
                    Get.to(() => ChatList());
                  } else {
                    Get.toNamed(Routes.login);
                  }
                },
                child: Center(
                  child: bg.Badge(
                    badgeStyle: bg.BadgeStyle(
                      badgeColor: Colors.transparent, // Colors.red,
                      shape: bg.BadgeShape.circle,
                    ),
                    badgeContent: Text(''),
                    badgeAnimation: bg.BadgeAnimation.slide(),
                    position: bg.BadgePosition.topEnd(end: 14, top: 3),
                    child: CircleAvatar(
                      radius: 24,
                      child: Container(
                        height: 50,
                        width: 50,
                        alignment: Alignment.center,
                        child: Image.asset(
                          "assets/images/chat-dots.png",
                          height: 25,
                          width: 25,
                          color: notifire.getwhiteblackcolor,
                        ),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                      ),
                      backgroundColor: notifire.getblackwhitecolor,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 10,
              ),
              InkWell(
                onTap: () {
                  if (getData.read("UserLogin") != null) {
                    Get.toNamed(Routes.notificationScreen);
                  } else {
                    Get.toNamed(Routes.login);
                  }
                },
                child: Center(
                  child: bg.Badge(
                    badgeStyle: bg.BadgeStyle(
                      badgeColor: Colors.red,
                      shape: bg.BadgeShape.circle,
                    ),
                    badgeContent: Text(''),
                    badgeAnimation: bg.BadgeAnimation.slide(),
                    position: bg.BadgePosition.topEnd(end: 14, top: 3),
                    child: CircleAvatar(
                      radius: 24,
                      child: Container(
                        height: 50,
                        width: 50,
                        alignment: Alignment.center,
                        child: Image.asset(
                          "assets/images/Notification.png",
                          height: 25,
                          width: 25,
                          color: notifire.getwhiteblackcolor,
                        ),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                      ),
                      backgroundColor: notifire.getblackwhitecolor,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 10,
              ),
            ],
          ),
        ),
        body: RefreshIndicator(
          color: Darkblue,
          onRefresh: () async {
            await Future.wait([
              homePageController.getHomeDataApi(
                countryId: getData.read("countryId"),
              ),
              homePageController.getCatWiseData(
                cId: "0",
                countryId: getData.read("countryId"),
              ),
            ]);
          },
          child: GetBuilder<HomePageController>(builder: (homePageController) {
            return SingleChildScrollView(
              physics: BouncingScrollPhysics(),
              child: homePageController.isLoading
                  ? Column(
                      children: [
                        SizedBox(
                          height: 10,
                        ),
                        _homeSearchHero(),
                        SizedBox(
                          height: 20,
                        ),
                        categoryAndSeeAllWidget("Featured".tr, "See All".tr),
                        listFeatured(),
                        categoryAndSeeAllWidget(
                            "Our Listings".tr, "See All".tr),
                        SizedBox(
                          height: 55,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: ListView.builder(
                              itemCount: homePageController
                                  .homeDatatInfo!.homeData!.catlist!.length,
                              scrollDirection: Axis.horizontal,
                              itemBuilder: (context, index) {
                                return InkWell(
                                  onTap: () {
                                    homePageController
                                        .changeCategoryIndex(index);

                                    homePageController.getCatWiseData(
                                      cId: homePageController.homeDatatInfo!
                                          .homeData!.catlist![index].id,
                                      countryId: getData.read("countryId"),
                                    );
                                  },
                                  child: Container(
                                    height: 50,
                                    padding: EdgeInsets.all(8),
                                    margin: EdgeInsets.only(
                                        left: 5, right: 5, top: 7, bottom: 7),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          height: 30,
                                          width: 30,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: homePageController
                                                        .catCurrentIndex ==
                                                    index
                                                ? WhiteColor.withValues(
                                                    alpha: 0.18)
                                                : blueColor.withValues(
                                                    alpha: 0.10),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            _listingCategoryIcon(
                                              homePageController
                                                      .homeDatatInfo
                                                      ?.homeData
                                                      ?.catlist?[index]
                                                      .title ??
                                                  '',
                                            ),
                                            size: 20,
                                            color: homePageController
                                                        .catCurrentIndex ==
                                                    index
                                                ? WhiteColor
                                                : blueColor,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 5,
                                        ),
                                        Text(
                                          homePageController
                                                  .homeDatatInfo
                                                  ?.homeData!
                                                  .catlist![index]
                                                  .title ??
                                              "",
                                          style: TextStyle(
                                            fontFamily: FontFamily.gilroyBold,
                                            color: homePageController
                                                        .catCurrentIndex ==
                                                    index
                                                ? WhiteColor
                                                : blueColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: blueColor, width: 2),
                                      borderRadius: BorderRadius.circular(25),
                                      color:
                                          homePageController.catCurrentIndex ==
                                                  index
                                              ? blueColor
                                              : notifire.getbgcolor,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        homePageController.isCatWise
                            ? homePageController
                                    .catWiseInfo!.propertyCat!.isNotEmpty
                                ? Padding(
                                    padding: const EdgeInsets.only(
                                        left: 8, right: 8, bottom: 10),
                                    child: GridView.builder(
                                      itemCount: homePageController
                                          .catWiseInfo?.propertyCat!.length,
                                      shrinkWrap: true,
                                      physics: NeverScrollableScrollPhysics(),
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisExtent: 250,
                                      ),
                                      itemBuilder: (context, index) {
                                        return InkWell(
                                          onTap: () async {
                                            homePageController
                                                .chnageObjectIndex(index);
                                            Get.toNamed(Routes.viewDataScreen,
                                                arguments: {
                                                  "id": homePageController
                                                      .catWiseInfo
                                                      ?.propertyCat![index]
                                                      .id
                                                });
                                            setState(() {
                                              homePageController.rate =
                                                  homePageController
                                                          .catWiseInfo
                                                          ?.propertyCat![index]
                                                          .rate ??
                                                      "";
                                            });
                                          },
                                          child: Container(
                                            height: 250,
                                            margin: EdgeInsets.all(8),
                                            child: Column(
                                              children: [
                                                Stack(
                                                  children: [
                                                    Container(
                                                      height: 140,
                                                      width: Get.size.width,
                                                      margin: EdgeInsets.only(
                                                        right: 8,
                                                        left: 8,
                                                        top: 8,
                                                      ),
                                                      child: ClipRRect(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(15),
                                                        child: FadeInImage
                                                            .assetNetwork(
                                                          fadeInCurve:
                                                              Curves.easeInCirc,
                                                          placeholder:
                                                              "assets/images/ezgif.com-crop.gif",
                                                          height: 130,
                                                          width: Get.size.width,
                                                          imageErrorBuilder:
                                                              (context, error,
                                                                  stackTrace) {
                                                            return Center(
                                                              child:
                                                                  Image.asset(
                                                                "assets/images/emty.gif",
                                                                fit: BoxFit
                                                                    .cover,
                                                                height:
                                                                    Get.height,
                                                              ),
                                                            );
                                                          },
                                                          image:
                                                              "${Config.imageUrl}${homePageController.catWiseInfo?.propertyCat![index].image ?? ""}",
                                                          fit: BoxFit.cover,
                                                        ),
                                                      ),
                                                    ),
                                                    homePageController
                                                                .catWiseInfo
                                                                ?.propertyCat![
                                                                    index]
                                                                .buyorrent ==
                                                            "1"
                                                        ? Positioned(
                                                            top: 15,
                                                            right: 20,
                                                            child: Container(
                                                              height: 30,
                                                              width: 45,
                                                              child: Row(
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment
                                                                        .center,
                                                                children: [
                                                                  Container(
                                                                    margin: const EdgeInsets
                                                                        .fromLTRB(
                                                                        0,
                                                                        0,
                                                                        3,
                                                                        0),
                                                                    child: Image
                                                                        .asset(
                                                                      "assets/images/Rating.png",
                                                                      height:
                                                                          15,
                                                                      width: 15,
                                                                    ),
                                                                  ),
                                                                  Text(
                                                                    "${homePageController.catWiseInfo?.propertyCat![index].rate ?? ""}",
                                                                    style:
                                                                        TextStyle(
                                                                      fontFamily:
                                                                          FontFamily
                                                                              .gilroyMedium,
                                                                      color:
                                                                          blueColor,
                                                                    ),
                                                                  )
                                                                ],
                                                              ),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: Color(
                                                                    0xFFedeeef),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            15),
                                                              ),
                                                            ),
                                                          )
                                                        : SizedBox.shrink(),
                                                    // REMOVE THE BOOK TAG
                                                    // Positioned(
                                                    //     top: 15,
                                                    //     right: 20,
                                                    //     child: Container(
                                                    //       height: 30,
                                                    //       width: 60,
                                                    //       alignment:
                                                    //           Alignment
                                                    //               .center,
                                                    //       child: Text(
                                                    //         "BOOK".tr,
                                                    //         // "BUY".tr,
                                                    //         style: TextStyle(
                                                    //             color:
                                                    //                 blueColor,
                                                    //             fontWeight:
                                                    //                 FontWeight
                                                    //                     .w600),
                                                    //       ),
                                                    //       decoration:
                                                    //           BoxDecoration(
                                                    //         color: Color(
                                                    //             0xFFedeeef),
                                                    //         borderRadius:
                                                    //             BorderRadius
                                                    //                 .circular(
                                                    //                     15),
                                                    //       ),
                                                    //     ),
                                                    //   ),
                                                  ],
                                                ),
                                                Expanded(
                                                  child: Container(
                                                    height: 128,
                                                    width: Get.size.width,
                                                    margin: EdgeInsets.all(5),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  left: 10),
                                                          child: Text(
                                                            homePageController
                                                                    .catWiseInfo
                                                                    ?.propertyCat![
                                                                        index]
                                                                    .title ??
                                                                "",
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              fontSize: 17,
                                                              fontFamily:
                                                                  FontFamily
                                                                      .gilroyBold,
                                                              color: notifire
                                                                  .getwhiteblackcolor,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ),
                                                        ),
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  left: 10,
                                                                  top: 6),
                                                          child: Row(
                                                            children: [
                                                              SvgPicture.asset(
                                                                "assets/images/location.svg",
                                                                height: 16,
                                                                colorFilter: ColorFilter.mode(
                                                                    notifire
                                                                        .getwhiteblackcolor,
                                                                    BlendMode
                                                                        .srcIn),
                                                              ),
                                                              SizedBox(
                                                                width: 2,
                                                              ),
                                                              Flexible(
                                                                child: Text(
                                                                  homePageController
                                                                          .catWiseInfo
                                                                          ?.propertyCat![
                                                                              index]
                                                                          .city ??
                                                                      "",
                                                                  maxLines: 1,
                                                                  style:
                                                                      TextStyle(
                                                                    color: notifire
                                                                        .getgreycolor,
                                                                    fontFamily:
                                                                        FontFamily
                                                                            .gilroyMedium,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  left: 10),
                                                          child: Row(
                                                            children: [
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        top: 7),
                                                                child: Text(
                                                                  "${currency}" +
                                                                      AppFormater
                                                                          .formatAmount(
                                                                        double.tryParse(homePageController.catWiseInfo?.propertyCat![index].price ??
                                                                                "0") ??
                                                                            0,
                                                                      ),
                                                                  // "${currency}${homePageController.catWiseInfo?.propertyCat![index].price ?? ""}",
                                                                  style:
                                                                      TextStyle(
                                                                    color:
                                                                        blueColor,
                                                                    fontFamily:
                                                                        FontFamily
                                                                            .gilroyBold,
                                                                    fontSize:
                                                                        17,
                                                                  ),
                                                                ),
                                                              ),
                                                              homePageController
                                                                          .catWiseInfo
                                                                          ?.propertyCat![
                                                                              index]
                                                                          .buyorrent ==
                                                                      "1"
                                                                  ? Padding(
                                                                      padding: const EdgeInsets
                                                                          .only(
                                                                          left:
                                                                              3,
                                                                          top:
                                                                              7),
                                                                      child:
                                                                          Text(
                                                                        "/night"
                                                                            .tr,
                                                                        style:
                                                                            TextStyle(
                                                                          color:
                                                                              notifire.getgreycolor,
                                                                          fontFamily:
                                                                              FontFamily.gilroyMedium,
                                                                        ),
                                                                      ),
                                                                    )
                                                                  : Text(""),
                                                            ],
                                                          ),
                                                        )
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                  color:
                                                      notifire.getborderColor),
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                              color: notifire.getbgcolor,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 5),
                                    child: Column(
                                      children: [
                                        SizedBox(height: Get.height * 0.10),
                                        Image(
                                          image: AssetImage(
                                            "assets/images/Door Icon.png",
                                          ),
                                          height: 110,
                                          width: 110,
                                        ),
                                        Center(
                                          child: SizedBox(
                                            width: Get.width * 0.80,
                                            child: Text(
                                              "Nothing here yet,\n but your next move could change that"
                                                  .tr,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: notifire.getgreycolor,
                                                fontFamily:
                                                    FontFamily.gilroyBold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                            : Center(
                                child: FastSpinner(
                                  color: Darkblue,
                                ),
                              )
                      ],
                    )
                  : SizedBox(
                      height: Get.height,
                      width: Get.width,
                      child: Center(
                        child: FastSpinner(
                          color: Darkblue,
                        ),
                      ),
                    ),
            );
          }),
        ),
      ),
    );
  }

  Widget searchWidget() {
    SearchPropertyController searchController =
        Get.put(SearchPropertyController());
    return InkWell(
      onTap: () {
        searchController.search.text = "";
        Get.toNamed(Routes.homeSearchScreen);
      },
      child: Container(
        height: 50,
        width: Get.size.width,
        margin: EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Image.asset(
                "assets/images/SearchHomescreen.png",
                height: 22,
                width: 22,
                fit: BoxFit.cover,
                color: notifire.getlightblack,
              ),
            ),
            Text(
              "Search".tr,
              style: TextStyle(
                fontFamily: FontFamily.gilroyMedium,
                color: notifire.getlightblack,
              ),
            ),
          ],
        ),
        decoration: BoxDecoration(
          color: notifire.getlightblackwhite,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _homeSearchHero() {
    final imageUrl =
        homePageController.homeDatatInfo?.homeData?.homeHeroImageUrl;
    return Container(
      height: 265,
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0xFF39434B),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageUrl != null)
            Image.network(
              imageUrl,
              key: ValueKey(imageUrl),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xB3000000)],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Find a place that feels like home",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontFamily: FontFamily.gilroyBold,
                  ),
                ),
                const SizedBox(height: 14),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _showHomeSearchForm,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 15),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, color: Darkblue),
                          const SizedBox(width: 10),
                          const Expanded(
                              child: Text("Where do you want to stay?")),
                          Icon(Icons.arrow_forward_rounded, color: Darkblue),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showHomeSearchForm() async {
    final searchController = Get.find<SearchPropertyController>();
    final locationFocusNode = FocusNode();
    // Every visit starts a fresh search instead of carrying the previous
    // bedroom and amenity selections back into the sheet.
    searchController.search.clear();
    filterController.clearAllFilters();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .82,
          ),
          decoration: BoxDecoration(
            color: notifire.getbgcolor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Column(
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: notifire.getgreycolor.withValues(alpha: .45),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Find your stay",
                            style: TextStyle(
                              fontSize: 22,
                              color: notifire.getwhiteblackcolor,
                              fontFamily: FontFamily.gilroyBold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: Icon(
                            Icons.close_rounded,
                            color: notifire.getwhiteblackcolor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: notifire.getborderColor),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Location",
                        style: TextStyle(
                          color: notifire.getwhiteblackcolor,
                          fontFamily: FontFamily.gilroyBold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      RawAutocomplete<String>(
                        textEditingController: searchController.search,
                        focusNode: locationFocusNode,
                        optionsBuilder: (value) {
                          final query = value.text.trim().toLowerCase();
                          if (query.isEmpty) return lagosLocationOptions;
                          return lagosLocationOptions.where(
                            (location) =>
                                location.toLowerCase().contains(query),
                          );
                        },
                        onSelected: (location) {
                          searchController.search.text = location;
                        },
                        fieldViewBuilder: (_, controller, focusNode, onSubmit) {
                          return TextField(
                            controller: controller,
                            focusNode: focusNode,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => onSubmit(),
                            style: TextStyle(
                              color: notifire.getwhiteblackcolor,
                              fontFamily: FontFamily.gilroyMedium,
                            ),
                            decoration: InputDecoration(
                              hintText: "Search area or neighbourhood",
                              hintStyle:
                                  TextStyle(color: notifire.getgreycolor),
                              prefixIcon: Icon(
                                Icons.location_on_outlined,
                                color: Darkblue,
                              ),
                              suffixIcon: Icon(
                                Icons.arrow_drop_down,
                                color: notifire.getgreycolor,
                              ),
                              filled: true,
                              fillColor: notifire.getblackwhitecolor,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: notifire.getborderColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: Darkblue, width: 1.5),
                              ),
                            ),
                          );
                        },
                        optionsViewBuilder: (_, onSelected, options) {
                          final matches = options.toList();
                          return Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              color: notifire.getblackwhitecolor,
                              elevation: 8,
                              borderRadius: BorderRadius.circular(12),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 240,
                                  maxWidth: 520,
                                ),
                                child: ListView.separated(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  shrinkWrap: true,
                                  itemCount: matches.length,
                                  separatorBuilder: (_, __) => Divider(
                                    height: 1,
                                    color: notifire.getborderColor,
                                  ),
                                  itemBuilder: (_, index) => ListTile(
                                    dense: true,
                                    leading: Icon(
                                      Icons.location_on_outlined,
                                      color: Darkblue,
                                    ),
                                    title: Text(
                                      matches[index],
                                      style: TextStyle(
                                        color: notifire.getwhiteblackcolor,
                                        fontFamily: FontFamily.gilroyMedium,
                                      ),
                                    ),
                                    onTap: () => onSelected(matches[index]),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      Text(
                        "Bedrooms",
                        style: TextStyle(
                          color: notifire.getwhiteblackcolor,
                          fontFamily: FontFamily.gilroyBold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Obx(
                        () => Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _homeFilterChoice(
                              label: "Any",
                              selected:
                                  filterController.selectedRooms.value == null,
                              onTap: () =>
                                  filterController.selectedRooms.value = null,
                            ),
                            ...List.generate(
                              6,
                              (index) => _homeFilterChoice(
                                label: "${index + 1}",
                                selected:
                                    filterController.selectedRooms.value ==
                                        index + 1,
                                onTap: () => filterController
                                    .selectedRooms.value = index + 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        "House Type",
                        style: TextStyle(
                          color: notifire.getwhiteblackcolor,
                          fontFamily: FontFamily.gilroyBold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GetBuilder<DashBoardController>(
                        builder: (propertyTypes) => Obx(
                          () => Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _homeFilterChoice(
                                label: 'Any',
                                selected: filterController
                                        .selectedPropertyTypeId.value ==
                                    null,
                                onTap: () => filterController
                                  ..selectedPropertyTypeId.value = null
                                  ..selectedPropertyTypeName.value = null,
                              ),
                              ...(propertyTypes.proTypeInfo?.typelist ??
                                      const [])
                                  .where((type) =>
                                      type.id?.isNotEmpty == true &&
                                      type.title?.isNotEmpty == true)
                                  .map(
                                    (type) => _homeFilterChoice(
                                      label: type.title!,
                                      selected: filterController
                                              .selectedPropertyTypeId.value ==
                                          type.id,
                                      onTap: () {
                                        filterController.selectedPropertyTypeId
                                            .value = type.id;
                                        filterController
                                            .selectedPropertyTypeName
                                            .value = type.title;
                                      },
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        "Amenities",
                        style: TextStyle(
                          color: notifire.getwhiteblackcolor,
                          fontFamily: FontFamily.gilroyBold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Choose only what matters for this stay",
                        style: TextStyle(
                          color: notifire.getgreycolor,
                          fontFamily: FontFamily.gilroyMedium,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GetBuilder<SearchFilterController>(
                        builder: (filters) => filters.amenityOptions.isEmpty
                            ? LinearProgressIndicator(color: Darkblue)
                            : Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: filters.amenityOptions
                                    .map(
                                      (amenity) => _homeFilterChoice(
                                        label: amenity.name,
                                        icon: amenity.icon,
                                        selected: filters.selectedAmenities
                                            .contains(amenity.name),
                                        onTap: () => filters.toggleAmenity(
                                          amenity.name,
                                          amenity.id,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                decoration: BoxDecoration(
                  color: notifire.getbgcolor,
                  border: Border(
                    top: BorderSide(color: notifire.getborderColor),
                  ),
                ),
                child: GestButton(
                  Width: double.infinity,
                  height: 52,
                  buttoncolor: Darkblue,
                  buttontext: "Search properties",
                  style: TextStyle(
                    color: WhiteColor,
                    fontFamily: FontFamily.gilroyBold,
                    fontSize: 16,
                  ),
                  onclick: () {
                    Navigator.pop(sheetContext);
                    searchController.changeValueUpdate(
                      searchController.search.text.trim(),
                    );
                    searchController.getSearchData(
                      countryId: getData.read("countryId"),
                      rooms: filterController.selectedRooms.value,
                      facility: filterController.selectedAmenitiesIds,
                      facilityNames:
                          filterController.selectedAmenities.toList(),
                      minPrice: filterController.effectiveMinPrice,
                      maxPrice: filterController.effectiveMaxPrice,
                      propertyTypeId:
                          filterController.selectedPropertyTypeId.value,
                      propertyTypeName:
                          filterController.selectedPropertyTypeName.value,
                    );
                    Get.toNamed(Routes.homeSearchScreen);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    locationFocusNode.dispose();
  }

  Widget _homeFilterChoice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return Material(
      color: selected ? Darkblue : notifire.getblackwhitecolor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? Darkblue : notifire.getborderColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? WhiteColor : Darkblue,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? WhiteColor : notifire.getwhiteblackcolor,
                  fontFamily: FontFamily.gilroyMedium,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _listingCategoryIcon(String title) {
    final category = title.toLowerCase().replaceAll('-', ' ');
    if (category.contains('self contained') ||
        category.contains('self contain')) {
      return Icons.meeting_room_rounded;
    }
    if (category.contains('bungalow')) return Icons.cottage_rounded;
    if (category.contains('flat') || category.contains('apartment')) {
      return Icons.apartment_rounded;
    }
    if (category.contains('house')) return Icons.house_rounded;
    return Icons.home_work_rounded;
  }

  Widget categoryAndSeeAllWidget(String name, String buttonName) {
    return Row(
      children: [
        SizedBox(
          width: 16,
        ),
        Text(
          name,
          style: TextStyle(
            fontSize: 17,
            fontFamily: FontFamily.gilroyBold,
            color: notifire.getwhiteblackcolor,
          ),
        ),
        Spacer(),
        TextButton(
          onPressed: () {
            if (name == "Featured".tr) {
              Get.toNamed(Routes.featuredScreen);
            }
            if (name == "Our Listings".tr) {
              Get.toNamed(Routes.ourRecommendationScreen);
              homePageController.getCatWiseData(
                  cId: "0", countryId: getData.read("countryId"));
            }
          },
          child: Text(
            buttonName,
            style: TextStyle(
              color: Darkblue,
              fontFamily: FontFamily.gilroyBold,
            ),
          ),
        ),
        SizedBox(
          width: 10,
        ),
      ],
    );
  }

  Widget listFeatured() {
    return GetBuilder<HomePageController>(builder: (context) {
      return SizedBox(
        height: 320,
        width: Get.size.width,
        child: homePageController
                .homeDatatInfo!.homeData!.featuredProperty!.isNotEmpty
            ? ListView.builder(
                padding: const EdgeInsets.only(left: 6),
                itemCount: homePageController
                    .homeDatatInfo?.homeData!.featuredProperty!.length,
                scrollDirection: Axis.horizontal,
                physics: BouncingScrollPhysics(),
                itemBuilder: (context, index1) {
                  currency =
                      homePageController.homeDatatInfo?.homeData!.currency ??
                          "";
                  return InkWell(
                    onTap: () async {
                      setState(() {
                        Get.toNamed(Routes.viewDataScreen, arguments: {
                          "id": homePageController.homeDatatInfo?.homeData!
                              .featuredProperty![index1].id
                        });
                        homePageController.rate = homePageController
                                .homeDatatInfo
                                ?.homeData!
                                .featuredProperty![index1]
                                .rate ??
                            "";
                      });
                      print(
                          "IDDD ? >> >>> >>> >>> > ${homePageController.homeDatatInfo?.homeData!.featuredProperty![index1].id}");
                      homePageController.chnageObjectIndex(index1);
                    },
                    child: Container(
                      height: 320,
                      width: 240,
                      margin: EdgeInsets.all(10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Stack(
                          children: [
                            SizedBox(
                              height: 320,
                              width: 240,
                              child: FadeInImage.assetNetwork(
                                fadeInCurve: Curves.easeInCirc,
                                placeholder: "assets/images/ezgif.com-crop.gif",
                                height: 320,
                                width: 240,
                                placeholderCacheHeight: 320,
                                placeholderCacheWidth: 240,
                                placeholderFit: BoxFit.fill,
                                imageErrorBuilder:
                                    (context, error, stackTrace) {
                                  return Center(
                                    child: Image.asset(
                                      "assets/images/emty.gif",
                                      fit: BoxFit.cover,
                                      height: Get.height,
                                    ),
                                  );
                                },
                                image:
                                    "${Config.imageUrl}${homePageController.homeDatatInfo?.homeData!.featuredProperty![index1].image ?? ""}",
                                fit: BoxFit.cover,
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  stops: [0.6, 0.8, 1.5],
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.5),
                                    Colors.black.withValues(alpha: 0.5),
                                  ],
                                ),
                              ),
                            ),
                            homePageController.homeDatatInfo?.homeData!
                                        .featuredProperty![index1].buyorrent ==
                                    "1"
                                ? Positioned(
                                    top: 15,
                                    right: 20,
                                    child: Container(
                                      height: 30,
                                      width: 45,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            margin: const EdgeInsets.fromLTRB(
                                                0, 0, 3, 0),
                                            child: Image.asset(
                                              "assets/images/Rating.png",
                                              height: 15,
                                              width: 15,
                                            ),
                                          ),
                                          Text(
                                            "${homePageController.homeDatatInfo?.homeData!.featuredProperty![index1].rate ?? ""}",
                                            style: TextStyle(
                                              fontFamily:
                                                  FontFamily.gilroyMedium,
                                              color: blueColor,
                                            ),
                                          )
                                        ],
                                      ),
                                      decoration: BoxDecoration(
                                        color: Color(0xFFedeeef),
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                    ),
                                  )
                                : SizedBox.shrink(),
                            // REMOVE THE BOOK TAG
                            // Positioned(
                            //     top: 15,
                            //     right: 20,
                            //     child: Container(
                            //       height: 30,
                            //       width: 60,
                            //       alignment: Alignment.center,
                            //       child: Text(
                            //         "BOOK".tr,
                            //         // "BUY".tr,
                            //         style: TextStyle(
                            //             color: blueColor,
                            //             fontWeight: FontWeight.w600),
                            //       ),
                            //       decoration: BoxDecoration(
                            //         color: Color(0xFFedeeef),
                            //         borderRadius: BorderRadius.circular(15),
                            //       ),
                            //     ),
                            //   ),
                            Positioned(
                              bottom: 10,
                              child: SizedBox(
                                height: 130,
                                width: 240,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      height: 10,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 12, top: 10),
                                      child: Text(
                                        homePageController
                                                .homeDatatInfo
                                                ?.homeData!
                                                .featuredProperty![index1]
                                                .title ??
                                            "",
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontFamily: FontFamily.gilroyBold,
                                          color: WhiteColor,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 9, top: 8),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          SvgPicture.asset(
                                            "assets/images/location.svg",
                                            height: 15,
                                            colorFilter: ColorFilter.mode(
                                                WhiteColor, BlendMode.srcIn),
                                          ),
                                          SizedBox(width: 2),
                                          Flexible(
                                            child: Text(
                                              homePageController
                                                      .homeDatatInfo
                                                      ?.homeData!
                                                      .featuredProperty![index1]
                                                      .city ??
                                                  "",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily:
                                                    FontFamily.gilroyMedium,
                                                color: WhiteColor,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding:
                                          EdgeInsets.only(left: 12, top: 11),
                                      child: SizedBox(
                                        height: 13,
                                        child: ListView.builder(
                                          scrollDirection: Axis.horizontal,
                                          itemCount: facilities.length,
                                          itemBuilder: (context, index) {
                                            return Row(
                                              children: [
                                                SvgPicture.asset(
                                                  facilities[index],
                                                  height: 12,
                                                ),
                                                SizedBox(
                                                  width: 5,
                                                ),
                                                index == 0
                                                    ? Text(
                                                        "${homePageController.homeDatatInfo?.homeData!.featuredProperty![index1].beds} Beds",
                                                        style: TextStyle(
                                                            fontFamily: FontFamily
                                                                .gilroyMedium,
                                                            color: WhiteColor,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            fontSize: 12),
                                                      )
                                                    : index == 1
                                                        ? Text(
                                                            "${homePageController.homeDatatInfo?.homeData!.featuredProperty![index1].bathroom} Bath",
                                                            style: TextStyle(
                                                                fontFamily:
                                                                    FontFamily
                                                                        .gilroyMedium,
                                                                color:
                                                                    WhiteColor,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                fontSize: 12),
                                                          )
                                                        : Text(
                                                            "${homePageController.homeDatatInfo?.homeData!.featuredProperty![index1].sqrft} Sqft",
                                                            style: TextStyle(
                                                                fontFamily:
                                                                    FontFamily
                                                                        .gilroyMedium,
                                                                color:
                                                                    WhiteColor,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                fontSize: 12),
                                                          ),
                                                SizedBox(
                                                  width: 8,
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              left: 12, top: 10),
                                          child: Text(
                                            '${currency}' +
                                                AppFormater.formatAmount(
                                                  double.tryParse(homePageController
                                                              .homeDatatInfo
                                                              ?.homeData!
                                                              .featuredProperty![
                                                                  index1]
                                                              .price ??
                                                          "0") ??
                                                      0,
                                                ),
                                            // "${currency}${homePageController.homeDatatInfo?.homeData!.featuredProperty![index1].price}",
                                            style: TextStyle(
                                              color: WhiteColor,
                                              fontFamily: FontFamily.gilroyBold,
                                              fontSize: 17,
                                            ),
                                          ),
                                        ),
                                        homePageController
                                                    .homeDatatInfo
                                                    ?.homeData!
                                                    .featuredProperty![index1]
                                                    .buyorrent ==
                                                "1"
                                            ? Padding(
                                                padding: const EdgeInsets.only(
                                                    left: 5, top: 10),
                                                child: Text(
                                                  "/night".tr,
                                                  style: TextStyle(
                                                    color: WhiteColor,
                                                    fontFamily:
                                                        FontFamily.gilroyMedium,
                                                  ),
                                                ),
                                              )
                                            : Text(""),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  );
                },
              )
            : Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                child: Column(
                  children: [
                    SizedBox(height: Get.height * 0.10),
                    Image(
                      image: AssetImage(
                        "assets/images/Door Icon.png",
                      ),
                      height: 110,
                      width: 110,
                    ),
                    Center(
                      child: SizedBox(
                        width: Get.width * 0.80,
                        child: Text(
                          "Nothing here yet,\n but your next move could change that"
                              .tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: notifire.getgreycolor,
                            fontFamily: FontFamily.gilroyBold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      );
    });
  }
}

late AndroidNotificationChannel channel;
late FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;

void listenFCM() {
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;
    if (notification != null && android != null && !kIsWeb) {
      flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
              presentBadge: true,
            ),
          ),
          payload: jsonEncode({
            "name": message.data["name"],
            "id": message.data["id"],
            "propic": message.data["propic"]
          }));
    }
  });
}

Future<void> initializeNotifications() async {
  flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  final DarwinInitializationSettings initializationSettingsIos =
      DarwinInitializationSettings();

  final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid, iOS: initializationSettingsIos);

  await flutterLocalNotificationsPlugin.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
  );
}

Future<void> onDidReceiveNotificationResponse(
    NotificationResponse response) async {
  final payload = response.payload;
  if (payload != null) {
    final data = jsonDecode(payload);
    if (data is Map<String, dynamic>) {
      await routeNotificationData(data);
    }
  }
}

Future<void> onDidReceiveLocalNotification(
    int id, String? title, String? body, String? payload) async {
  if (payload != null) {
    final data = jsonDecode(payload);
    if (data is Map<String, dynamic>) {
      await routeNotificationData(data);
    }
  }
}

void handleFCMNavigation() async {
  // Case: App terminated
  RemoteMessage? initialMessage =
      await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    navigateToChat(initialMessage);
  }

  // Case: App opened from background
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    navigateToChat(message);
  });
}

void navigateToChat(RemoteMessage message) {
  unawaited(routeNotificationData(
    message.data,
    title: message.notification?.title,
  ));
}

Future<void> routeNotificationData(
  Map<String, dynamic> data, {
  String? title,
}) async {
  final type = data['type']?.toString().toLowerCase();
  if (type == 'chat' ||
      (type == null &&
          (data.containsKey('sender_uid') || data.containsKey('id')))) {
    final userId = (data['sender_uid'] ?? data['id'])?.toString();
    if (userId == null || userId.isEmpty) return;
    Get.to(ChatPage(
      proPic: data['propic']?.toString() ?? 'null',
      resiverUserId: userId,
      resiverUseremail: data['name']?.toString() ?? 'Chat',
    ));
    return;
  }
  if (type == 'booking' || type == 'booking_payment_failed') {
    final bookingId = data['booking_id']?.toString();
    if (bookingId == null || bookingId.isEmpty) return;
    final isHostBooking = type == 'booking' &&
        (title?.toLowerCase().contains('new booking') ?? false);
    if (isHostBooking) {
      final controller = Get.find<BookingController>();
      await controller.getBookingDetails(bookId: bookingId);
      if (controller.proDetailsInfo?.bookdetails != null) {
        Get.toNamed(Routes.eReceiptProScreen,
            arguments: const {'Completed': 'Active'});
      }
    } else {
      final controller = Get.find<BookingDetailsController>();
      await controller.getbookingDetails(bookId: bookingId);
      if (controller.bookDetailsInfo?.bookdetails != null) {
        Get.toNamed(Routes.eReceiptScreen,
            arguments: const {'Completed': 'Active'});
      }
    }
    return;
  }
  if (type == 'enquiry') {
    await Get.find<EnquiryController>().enquiryListApi();
    Get.toNamed(Routes.enquiryScreen, arguments: {
      'enquiry_id': data['enquiry_id']?.toString(),
      'prop_id': data['prop_id']?.toString(),
    });
  }
}

Future<void> loadFCM() async {
  if (!kIsWeb) {
    channel = const AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      importance: Importance.high,
      enableVibration: true,
    );

    flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }
}
