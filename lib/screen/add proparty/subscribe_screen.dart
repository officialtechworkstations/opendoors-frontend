// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, sort_child_properties_last, sized_box_for_whitespace, unnecessary_brace_in_string_interps, prefer_adjacent_string_concatenation, unused_field, prefer_interpolation_to_compose_strings, avoid_print, unrelated_type_equality_checks

import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/controller/paystack_controller.dart';
import 'package:opendoors/controller/reviewsummary_controller.dart';
import 'package:opendoors/controller/subscribe_controller.dart';
import 'package:opendoors/controller/wallet_controller.dart';
import 'package:opendoors/model/fontfamily_model.dart';
import 'package:opendoors/screen/home_screen.dart';
import 'package:opendoors/screen/payment/FlutterWave.dart';
import 'package:opendoors/screen/payment/InputFormater.dart';
import 'package:opendoors/screen/payment/PaymentCard.dart';
import 'package:opendoors/screen/payment/Paytm.dart';
import 'package:opendoors/screen/payment/StripeWeb.dart';
import 'package:opendoors/screen/paypal/flutter_paypal.dart';
import 'package:opendoors/utils/Colors.dart';
import 'package:opendoors/utils/Custom_widget.dart';
import 'package:opendoors/utils/Dark_lightmode.dart';
import 'package:opendoors/utils/formaters.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../payment/2checkout.dart';
import '../payment/Paystackweb.dart';
import '../payment/khalti.dart';
import '../payment/mercadopago.dart';
import '../payment/midtrans.dart';
import '../payment/payfast.dart';
import '../payment/senangpay.dart';
import 'package:opendoors/utils/fast_spinner.dart';

class SubscribeScreen extends StatefulWidget {
  const SubscribeScreen({super.key});

  @override
  State<SubscribeScreen> createState() => _SubscribeScreenState();
}

class _SubscribeScreenState extends State<SubscribeScreen> {
  SubscribeController subscribeController = Get.find();
  ReviewSummaryController reviewSummaryController = Get.find();
  PaystackController paystackController = Get.put(PaystackController());
  WalletController walletController = Get.put(WalletController());

  late Razorpay _razorpay;

  // final plugin = PaystackPlugin();

  int? _groupValue;
  String? selectidPay = "0";
  String razorpaykey = "";
  String paystackID = "";
  String? paymenttital;
  bool walletSwitch = false;

  double totalPayment = 0;
  double walletValue = 0;
  double walletMain = 0;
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
  void initState() {
    super.initState();
    subscribeController.currentIndex = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      subscribeController.selectDefaultPlan();
    });
    getdarkmodepreviousstate();
    walletController.getWalletReportData();
    print("PLAN DATA ${subscribeController.subscribeInfo?.packageData!}");
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  Widget build(BuildContext context) {
    notifire = Provider.of<ColorNotifire>(context, listen: true);
    return Scaffold(
      backgroundColor: notifire.getbgcolor,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Get.back();
          },
          icon: Icon(
            Icons.arrow_back,
            color: notifire.getwhiteblackcolor,
          ),
        ),
        elevation: 0,
        backgroundColor: notifire.getbgcolor,
        centerTitle: true,
        title: Column(
          children: [
            Text("Subscribe Plan".tr,
                style: TextStyle(
                    fontFamily: FontFamily.gilroyBold,
                    fontSize: 22,
                    color: notifire.getwhiteblackcolor)),
            Text('Choose a plan that fits your needs',
                style: TextStyle(
                    fontFamily: FontFamily.gilroyMedium,
                    fontSize: 13,
                    color: Colors.grey.shade500)),
          ],
        ),
      ),
      body: subscribeController.isPlanLoading
          ? Center(
              child: FastSpinner(
                color: Darkblue,
              ),
            )
          : SafeArea(
              child: Stack(
                children: [
                  SizedBox(
                    height: Get.size.height,
                    width: Get.size.width,
                    child: Column(
                      children: [
                        SizedBox(
                          height: 10,
                        ),
                        GetBuilder<SubscribeController>(builder: (context) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            subscribeController.selectDefaultPlan();
                          });
                          return Expanded(
                            child: subscribeController.isLoading
                                ? ListView.builder(
                                    itemCount: subscribeController
                                        .subscribeInfo?.packageData!.length,
                                    physics: BouncingScrollPhysics(),
                                    shrinkWrap: true,
                                    itemBuilder: (context, index) {
                                      return InkWell(
                                        onTap: () {
                                          subscribeController
                                              .changeSubscribe(index);
                                          subscribeController.price =
                                              subscribeController
                                                      .subscribeInfo
                                                      ?.packageData![index]
                                                      .price ??
                                                  "";
                                          subscribeController.planId =
                                              subscribeController
                                                      .subscribeInfo
                                                      ?.packageData![index]
                                                      .id ??
                                                  "";
                                        },
                                        child: Container(
                                          constraints: const BoxConstraints(
                                              minHeight: 118),
                                          width: Get.size.width,
                                          margin: const EdgeInsets.symmetric(
                                              horizontal: 18, vertical: 10),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 14),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Row(
                                                  children: [
                                                    SizedBox(
                                                      width: 10,
                                                    ),
                                                    subscribeController
                                                                .currentIndex ==
                                                            index
                                                        ? Image.asset(
                                                            "assets/images/Shape (1).png",
                                                            height: 17,
                                                            width: 17,
                                                            color: Colors.white,
                                                          )
                                                        : Image.asset(
                                                            "assets/images/Shape.png",
                                                            height: 17,
                                                            width: 17,
                                                          ),
                                                    SizedBox(
                                                      width: 15,
                                                    ),
                                                    Flexible(
                                                      child: Column(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            "${subscribeController.subscribeInfo?.packageData![index].title ?? ""} ${"Plan".tr}",
                                                            style: TextStyle(
                                                              color: subscribeController
                                                                          .currentIndex ==
                                                                      index
                                                                  ? Colors.white
                                                                  : notifire
                                                                      .getwhiteblackcolor,
                                                              fontFamily:
                                                                  FontFamily
                                                                      .gilroyBold,
                                                              fontSize: 16,
                                                            ),
                                                            maxLines: 2,
                                                          ),
                                                          SizedBox(
                                                            height: 3,
                                                          ),
                                                          Text(
                                                            "${subscribeController.subscribeInfo?.packageData![index].day ?? ""} ${"days".tr}",
                                                            style: TextStyle(
                                                              color: subscribeController
                                                                          .currentIndex ==
                                                                      index
                                                                  ? Colors.white
                                                                      .withValues(
                                                                          alpha:
                                                                              .82)
                                                                  : Colors.grey
                                                                      .shade400,
                                                              fontFamily:
                                                                  FontFamily
                                                                      .gilroyBold,
                                                              fontSize: 16,
                                                            ),
                                                          ),
                                                          SizedBox(
                                                            height: 3,
                                                          ),
                                                          InkWell(
                                                            onTap: () {
                                                              knowMoreSheet(
                                                                discription: subscribeController
                                                                        .subscribeInfo
                                                                        ?.packageData![
                                                                            index]
                                                                        .description ??
                                                                    "",
                                                                day: subscribeController
                                                                        .subscribeInfo
                                                                        ?.packageData![
                                                                            index]
                                                                        .day ??
                                                                    "",
                                                                image: subscribeController
                                                                        .subscribeInfo
                                                                        ?.packageData![
                                                                            index]
                                                                        .image ??
                                                                    "",
                                                              );
                                                            },
                                                            child: Text(
                                                              "Know More".tr,
                                                              style: TextStyle(
                                                                decoration:
                                                                    TextDecoration
                                                                        .underline,
                                                                fontFamily:
                                                                    FontFamily
                                                                        .gilroyMedium,
                                                                fontSize: 13,
                                                                color: subscribeController
                                                                            .currentIndex ==
                                                                        index
                                                                    ? Colors
                                                                        .white
                                                                    : const Color(
                                                                        0xFFFF5A12),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  SizedBox(
                                                    width: 10,
                                                  ),
                                                  Text(
                                                    '₦${AppFormater.formatAmount(double.tryParse(subscribeController.subscribeInfo?.packageData![index].price ?? "0") ?? 0)}',
                                                    style: TextStyle(
                                                      fontSize: 30,
                                                      fontFamily:
                                                          FontFamily.gilroyBold,
                                                      color: subscribeController
                                                                  .currentIndex ==
                                                              index
                                                          ? Colors.white
                                                          : notifire
                                                              .getwhiteblackcolor,
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    width: 3,
                                                  ),
                                                  SizedBox(
                                                    width: 10,
                                                  )
                                                ],
                                              ),
                                            ],
                                          ),
                                          decoration: BoxDecoration(
                                            color: subscribeController
                                                        .currentIndex ==
                                                    index
                                                ? const Color(0xFFFF5A12)
                                                : notifire.getblackwhitecolor,
                                            border: subscribeController
                                                        .currentIndex ==
                                                    index
                                                ? Border.all(
                                                    color:
                                                        const Color(0xFFFF8A32))
                                                : Border.all(
                                                    color: notifire
                                                        .getborderColor),
                                            borderRadius:
                                                BorderRadius.circular(24),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: .07),
                                                blurRadius: 16,
                                                offset: const Offset(0, 7),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : Center(
                                    child: FastSpinner(
                                      color: Darkblue,
                                    ),
                                  ),
                          );
                        }),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    child: Container(
                      height: 70,
                      width: Get.size.width,
                      child: Row(
                        children: [
                          GetBuilder<SubscribeController>(builder: (context) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(left: 20),
                                  child: Text(
                                    "Selected Plan".tr,
                                    style: TextStyle(
                                      fontFamily: FontFamily.gilroyBold,
                                      fontSize: 12,
                                      color: Colors.grey.shade400,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(left: 20),
                                  child: Text(
                                    "₦${AppFormater.formatAmount(double.tryParse(subscribeController.price) ?? 0)}",
                                    style: TextStyle(
                                      fontFamily: FontFamily.gilroyBold,
                                      fontSize: 20,
                                      color: Darkblue,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                          SizedBox(
                            width: 20,
                          ),
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              onTap: () {
                                setState(() {});
                                walletSwitch = false;
                                if (subscribeController.price != "") {
                                  walletMain = double.parse(
                                      "${walletController.walletInfo!.wallet}");
                                  totalPayment =
                                      double.parse(subscribeController.price);
                                  if (subscribeController.price != "0") {
                                    paymentSheett();
                                  } else {
                                    print("FAFA F ");
                                    getpackagePurchase("0");
                                    subscribeController.currentIndex = null;
                                    subscribeController.price = "";
                                  }
                                } else {
                                  showToastMessage(
                                      "Please Select Subscribe Plan".tr);
                                }
                              },
                              child: Container(
                                height: 70,
                                margin: EdgeInsets.all(10),
                                alignment: Alignment.center,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Continue".tr,
                                      style: TextStyle(
                                        fontFamily: FontFamily.gilroyBold,
                                        color: WhiteColor,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward_rounded,
                                        color: Colors.white),
                                  ],
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF5A12),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                            ),
                          )
                        ],
                      ),
                      decoration: BoxDecoration(
                        color: notifire.getblackwhitecolor,
                      ),
                    ),
                  )
                ],
              ),
            ),
    );
  }

  Future<void> knowMoreSheet({String? discription, day, image}) {
    return Get.bottomSheet(
      Container(
        width: Get.size.width,
        padding: EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Image.network(
                "${Config.imageUrl}${image}",
                height: 100,
                width: Get.size.width,
                fit: BoxFit.fill,
              ),
            ),
            SizedBox(
              height: 10,
            ),
            Padding(
              padding: const EdgeInsets.only(left: 15),
              child: Text(
                "Package Description:".tr,
                style: TextStyle(
                  fontFamily: FontFamily.gilroyBold,
                  fontSize: 16,
                  color: notifire.getwhiteblackcolor,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                left: 15,
                right: 10,
              ),
              child: HtmlWidget(
                discription ?? "",
                textStyle: TextStyle(
                  fontFamily: FontFamily.gilroyBold,
                  fontSize: 16,
                  color: Colors.grey.shade400,
                ),
              ),
            ),
            SizedBox(
              height: 10,
            ),
            Padding(
              padding: const EdgeInsets.only(left: 15),
              child: Row(
                children: [
                  Text(
                    "Validty: ".tr,
                    style: TextStyle(
                      fontFamily: FontFamily.gilroyBold,
                      fontSize: 16,
                      color: notifire.getwhiteblackcolor,
                    ),
                  ),
                  Text(
                    "${day} ${"Days".tr}",
                    style: TextStyle(
                      fontFamily: FontFamily.gilroyMedium,
                      fontSize: 14,
                      color: Colors.grey.shade400,
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
        decoration: BoxDecoration(
          color: notifire.getblackwhitecolor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
        ),
      ),
    );
  }

  Future paymentSheett() {
    return showModalBottomSheet(
      backgroundColor: notifire.getbgcolor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      context: context,
      builder: (context) {
        return walletController.isLoading
            ? Wrap(children: [
                StatefulBuilder(
                    builder: (BuildContext context, StateSetter setState) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 10),
                      Center(
                        child: Container(
                          height: Get.height / 80,
                          width: Get.width / 5,
                          decoration: const BoxDecoration(
                              color: Colors.grey,
                              borderRadius:
                                  BorderRadius.all(Radius.circular(20))),
                        ),
                      ),
                      SizedBox(height: Get.height / 50),
                      Row(
                        children: [
                          SizedBox(width: Get.width / 14),
                          Text("Select Payment Method".tr,
                              style: TextStyle(
                                  color: notifire.getwhiteblackcolor,
                                  fontSize: Get.height / 40,
                                  fontFamily: FontFamily.gilroyBold)),
                        ],
                      ),
                      SizedBox(height: Get.height / 50),
                      walletController.walletInfo!.wallet == "0"
                          ? SizedBox()
                          : Container(
                              margin:
                                  EdgeInsets.only(top: 10, left: 30, right: 30),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Image.asset(
                                          "assets/images/walletIcon.png",
                                          height: 30,
                                          color: Darkblue),
                                      SizedBox(
                                        width: 5,
                                      ),
                                      Text(
                                        "My Wallet (${currency}${AppFormater.formatAmount(walletMain)})",
                                        style: TextStyle(
                                            color: notifire.getwhiteblackcolor,
                                            fontSize: 17,
                                            fontFamily:
                                                FontFamily.gilroyMedium),
                                      ),
                                    ],
                                  ),
                                  FlutterSwitch(
                                    height: 24.0,
                                    padding: 1.0,
                                    toggleSize: 18.0,
                                    borderRadius: 15.0,
                                    width: 40,
                                    inactiveToggleColor:
                                        notifire.getdarkwhitecolor,
                                    activeColor: blueColor,
                                    inactiveColor: greyColor2,
                                    value: walletSwitch,
                                    onToggle: (bool value) {
                                      setState(() {
                                        walletSwitch = value;
                                        walletMain = double.parse(
                                            "${walletController.walletInfo!.wallet}");

                                        if (walletSwitch) {
                                          paymenttital = "Wallet";
                                          if (totalPayment > walletMain) {
                                            walletValue = walletMain;
                                            totalPayment -= walletValue;
                                            walletMain = 0;
                                          } else {
                                            walletValue = totalPayment;
                                            totalPayment -= totalPayment;
                                            double good = double.parse(
                                                "${walletController.walletInfo!.wallet}");
                                            walletMain = (good - walletValue);
                                          }
                                        } else {
                                          // isOnlyWallet = false;
                                          walletValue = 0;
                                          walletMain = double.parse(
                                              "${walletController.walletInfo!.wallet}");
                                          totalPayment = double.parse(
                                              subscribeController.price);
                                        }

                                        print(
                                            "WALLLET AMOUNT > > > > > ${walletMain}");
                                        print(
                                            "WALLLET Value > > > > > ${walletValue}");
                                        print(
                                            "MainAmount AMOUNT > > > > > ${totalPayment}");
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                      SizedBox(
                        height: Get.height * 0.50,
                        child: GetBuilder<ReviewSummaryController>(
                            builder: (context) {
                          return reviewSummaryController.isLodding
                              ? ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: reviewSummaryController
                                      .paymentInfo?.paymentdata!.length,
                                  itemBuilder: (ctx, i) {
                                    return reviewSummaryController.paymentInfo
                                                ?.paymentdata![i].sShow !=
                                            "0"
                                        ? totalPayment == 0
                                            ? Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 8,
                                                        horizontal: 10),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              15),
                                                      border: Border.all(
                                                        color: notifire
                                                            .getborderColor,
                                                      )),
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(10),
                                                        child: ClipRRect(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(10),
                                                          child: Image.network(
                                                            Config.imageUrl +
                                                                "${reviewSummaryController.paymentInfo!.paymentdata![i].img}",
                                                            height: 75,
                                                          ),
                                                        ),
                                                      ),
                                                      Flexible(
                                                        child: Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                                reviewSummaryController
                                                                        .paymentInfo
                                                                        ?.paymentdata![
                                                                            i]
                                                                        .title ??
                                                                    "",
                                                                style: TextStyle(
                                                                    fontSize:
                                                                        18,
                                                                    fontFamily:
                                                                        FontFamily
                                                                            .gilroyMedium,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                    color: notifire
                                                                        .getwhiteblackcolor)),
                                                            SizedBox(
                                                              height: 5,
                                                            ),
                                                            Text(
                                                              reviewSummaryController
                                                                      .paymentInfo
                                                                      ?.paymentdata![
                                                                          i]
                                                                      .subtitle ??
                                                                  "",
                                                              style: TextStyle(
                                                                  fontFamily:
                                                                      FontFamily
                                                                          .gilroyLight,
                                                                  color: notifire
                                                                      .getgreycolor,
                                                                  fontSize: 14),
                                                              maxLines: 3,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      Radio(
                                                        fillColor: WidgetStateColor
                                                            .resolveWith((states) =>
                                                                notifire
                                                                    .getborderColor),
                                                        activeColor:
                                                            buttonColor,
                                                        value: i,
                                                        groupValue: _groupValue,
                                                        onChanged: (value) {
                                                          setState(() {});
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              )
                                            : Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 8,
                                                        horizontal: 10),
                                                child: InkWell(
                                                  onTap: () async {
                                                    setState(() {
                                                      paystackID =
                                                          reviewSummaryController
                                                              .paymentInfo!
                                                              .paymentdata![i]
                                                              .attributes
                                                              .toString()
                                                              .split(",")
                                                              .last;
                                                      razorpaykey =
                                                          "${reviewSummaryController.paymentInfo!.paymentdata![i].attributes}";
                                                      paymenttital =
                                                          reviewSummaryController
                                                              .paymentInfo!
                                                              .paymentdata![i]
                                                              .title;
                                                      selectidPay =
                                                          reviewSummaryController
                                                                  .paymentInfo
                                                                  ?.paymentdata![
                                                                      i]
                                                                  .id ??
                                                              "";
                                                      _groupValue = i;
                                                    });
                                                  },
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(15),
                                                        border: Border.all(
                                                          color: selectidPay ==
                                                                  reviewSummaryController
                                                                      .paymentInfo
                                                                      ?.paymentdata![
                                                                          i]
                                                                      .id
                                                              ? buttonColor
                                                              : notifire
                                                                  .getborderColor,
                                                        )),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(10),
                                                          child: ClipRRect(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        10),
                                                            child:
                                                                Image.network(
                                                              Config.imageUrl +
                                                                  "${reviewSummaryController.paymentInfo!.paymentdata![i].img}",
                                                              height: 75,
                                                            ),
                                                          ),
                                                        ),
                                                        Flexible(
                                                          child: Column(
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              Text(
                                                                  reviewSummaryController
                                                                          .paymentInfo
                                                                          ?.paymentdata![
                                                                              i]
                                                                          .title ??
                                                                      "",
                                                                  style: TextStyle(
                                                                      fontSize:
                                                                          18,
                                                                      fontFamily:
                                                                          FontFamily
                                                                              .gilroyMedium,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                      color: notifire
                                                                          .getwhiteblackcolor)),
                                                              SizedBox(
                                                                height: 5,
                                                              ),
                                                              Text(
                                                                reviewSummaryController
                                                                        .paymentInfo
                                                                        ?.paymentdata![
                                                                            i]
                                                                        .subtitle ??
                                                                    "",
                                                                style: TextStyle(
                                                                    fontFamily:
                                                                        FontFamily
                                                                            .gilroyLight,
                                                                    color: notifire
                                                                        .getgreycolor,
                                                                    fontSize:
                                                                        14),
                                                                maxLines: 3,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        Radio(
                                                          fillColor: WidgetStateColor
                                                              .resolveWith((states) => i ==
                                                                      _groupValue
                                                                  ? blueColor
                                                                  : notifire
                                                                      .getborderColor),
                                                          activeColor:
                                                              buttonColor,
                                                          value: i,
                                                          groupValue:
                                                              _groupValue,
                                                          onChanged: (value) {
                                                            setState(() {});
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              )
                                        : SizedBox();
                                  },
                                )
                              : Center(
                                  child: FastSpinner(
                                    color: Darkblue,
                                  ),
                                );
                        }),
                      ),
                      Container(
                        height: 80,
                        width: Get.size.width,
                        alignment: Alignment.center,
                        child: GestButton(
                          Width: Get.size.width,
                          height: 50,
                          buttoncolor: blueColor,
                          margin: EdgeInsets.only(top: 10, left: 30, right: 30),
                          buttontext: "Continue".tr,
                          style: TextStyle(
                            fontFamily: FontFamily.gilroyBold,
                            color: WhiteColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          onclick: () async {
                            //!---- Stripe Payment ------
                            if (totalPayment == 0) {
                              getpackagePurchase("5");
                              showToastMessage("Payment Successfully");
                            } else if (paymenttital == "Razorpay") {
                              Get.back();
                              openCheckout();
                            } else if (paymenttital == "Pay TO Owner") {
                            } else if (paymenttital == "Paypal") {
                              List<String> keyList = razorpaykey.split(",");
                              print(keyList.toString());
                              paypalPayment(
                                totalPayment.toString(),
                                keyList[0],
                                keyList[1],
                              );
                            } else if (paymenttital == "Stripe") {
                              Get.back();
                              stripePayment();
                            } else if (paymenttital == "PayStack") {
                              // String key = razorpaykey.split(",").first;
                              // await plugin.initialize(publicKey: key);
                              paystackController
                                  .paystack(totalPayment.toString())
                                  .then(
                                (value) {
                                  print(
                                      "TOTAL PAYMENT ${paystackController.paystackData!.data!.authorizationUrl}");
                                  Get.to(() => Paystackweb(
                                            url: paystackController
                                                .paystackData!
                                                .data!
                                                .authorizationUrl,
                                            skID: paystackID,
                                          ))!
                                      .then((otid) {
                                    if (verifyPaystack == 1) {
                                      getpackagePurchase(otid);
                                      // homePageController.getHomeDataApi();
                                      showToastMessage("Payment Successfully");
                                    } else {
                                      Get.back();
                                    }
                                  });
                                },
                              );
                            } else if (paymenttital == "FlutterWave") {
                              Get.to(() => FlutterWave(
                                        totalAmount: totalPayment.toString(),
                                        email: getData
                                            .read("UserLogin")["email"]
                                            .toString(),
                                      ))!
                                  .then((otid) {
                                if (otid != null) {
                                  getpackagePurchase(otid);
                                  // homePageController.getHomeDataApi();
                                  subscribeController.price = "";
                                  showToastMessage("Payment Successfully");
                                } else {
                                  Get.back();
                                }
                              });
                            } else if (paymenttital == "Paytm") {
                              Get.to(() => PayTmPayment(
                                        totalAmount: totalPayment.toString(),
                                        uid: getData
                                            .read("UserLogin")["id"]
                                            .toString(),
                                      ))!
                                  .then((otid) {
                                if (otid != null) {
                                  getpackagePurchase(otid);
                                  subscribeController.price = "";
                                  showToastMessage("Payment Successfully");
                                } else {
                                  Get.back();
                                }
                              });
                            } else if (paymenttital == "SenangPay") {
                              Get.to(() => Senangpay(
                                        email: getData
                                            .read("UserLogin")["email"]
                                            .toString(),
                                        name: getData
                                            .read("UserLogin")["name"]
                                            .toString(),
                                        phone: getData
                                            .read("UserLogin")["mobile"]
                                            .toString(),
                                        totalAmount: totalPayment.toString(),
                                      ))!
                                  .then(
                                (otid) {
                                  if (otid != null) {
                                    getpackagePurchase(otid);
                                    showToastMessage("Payment Successfully");
                                  } else {
                                    Get.back();
                                  }
                                },
                              );
                            } else if (paymenttital == "Midtrans") {
                              Get.to(() => MidTrans(
                                        phonNumber: getData
                                            .read("UserLogin")["mobile"]
                                            .toString(),
                                        totalAmount: totalPayment.toString(),
                                        email: getData
                                            .read("UserLogin")["email"]
                                            .toString(),
                                      ))!
                                  .then((otid) {
                                if (otid != null) {
                                  getpackagePurchase(otid);
                                  showToastMessage("Payment Successfully");
                                } else {
                                  Get.back();
                                }
                              });
                            } else if (paymenttital == "MercadoPago") {
                              Get.to(() => MercadoPago(
                                        totalAmount: totalPayment.toString(),
                                        email: getData
                                            .read("UserLogin")["email"]
                                            .toString(),
                                      ))!
                                  .then((otid) {
                                if (otid != null) {
                                  getpackagePurchase(otid);
                                  showToastMessage("Payment Successfully");
                                } else {
                                  Get.back();
                                }
                              });
                            } else if (paymenttital == "Khalti Payment") {
                              Get.to(() => Khalti(
                                        // phonNumber: getData
                                        //     .read("UserLogin")["mobile"]
                                        //     .toString(),
                                        totalAmount: totalPayment.toString(),
                                        email: getData
                                            .read("UserLogin")["email"]
                                            .toString(),
                                      ))!
                                  .then((otid) {
                                if (otid != null) {
                                  getpackagePurchase(otid);
                                  showToastMessage("Payment Successfully");
                                } else {
                                  Get.back();
                                }
                              });
                            } else if (paymenttital == "2checkout") {
                              Get.to(() => CheckOutPayment(
                                        totalAmount: totalPayment.toString(),
                                        email: getData
                                            .read("UserLogin")["email"]
                                            .toString(),
                                      ))!
                                  .then((otid) {
                                if (otid != null) {
                                  getpackagePurchase(otid);
                                  showToastMessage("Payment Successfully");
                                } else {
                                  Get.back();
                                }
                              });
                            } else if (paymenttital == "Payfast") {
                              Get.to(() => PayFast(
                                        totalAmount: totalPayment.toString(),
                                        email: getData
                                            .read("UserLogin")["email"]
                                            .toString(),
                                      ))!
                                  .then((otid) {
                                if (otid != null) {
                                  getpackagePurchase(otid);
                                  showToastMessage("Payment Successfully");
                                } else {
                                  Get.back();
                                }
                              });
                            }
                          },
                        ),
                        decoration: BoxDecoration(
                          color: notifire.getblackwhitecolor,
                        ),
                      ),
                    ],
                  );
                }),
              ])
            : Row(
                children: [
                  Padding(
                    padding: EdgeInsets.all(20),
                    child: FastSpinner(
                      color: Darkblue,
                    ),
                  ),
                ],
              );
      },
    );
  }

  paypalPayment(
    String amt,
    String key,
    String secretKey,
  ) {
    print("----------->>" + key.toString());
    print("----------->>" + secretKey.toString());
    Get.back();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) {
          return UsePaypalScreen(
            sandboxMode: true,
            clientId: key,
            secretKey: secretKey,
            returnURL:
                "https://www.sandbox.paypal.com/cgi-bin/webscr?cmd=_express-checkout&token=EC-35S7886705514393E",
            cancelURL: Config.paymentBaseUrl + "restate/paypal/cancle.php",
            transactions: [
              {
                "amount": {
                  "total": amt,
                  "currency": "USD",
                  "details": {
                    "subtotal": amt,
                    "shipping": '0',
                    "shipping_discount": 0
                  }
                },
                "description": "The payment transaction description.",
                "item_list": {
                  "items": [
                    {
                      "name": "A demo product",
                      "quantity": 1,
                      "price": amt,
                      "currency": "USD"
                    }
                  ],
                }
              }
            ],
            note: "Contact us for any questions on your order.",
            onSuccess: (Map params) {
              Get.back();
              getpackagePurchase(params["paymentId"].toString());
              subscribeController.price = "";
              showToastMessage("Payment Successfully".tr);
            },
            onError: (error) {
              showToastMessage(error.toString());
            },
            onCancel: (params) {
              showToastMessage(params.toString());
            },
          );
        },
      ),
    );
  }

  Widget sugestlocationtype(
      {Function()? ontap,
      title,
      val,
      image,
      adress,
      radio,
      Color? borderColor,
      Color? titleColor}) {
    return StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
      return InkWell(
        splashColor: Colors.transparent,
        onTap: ontap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: Get.width / 18),
          child: Container(
            height: Get.height / 10,
            decoration: BoxDecoration(
                border: Border.all(color: borderColor!, width: 1),
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(11)),
            child: Row(
              children: [
                SizedBox(width: Get.width / 55),
                Container(
                    height: Get.height / 12,
                    width: Get.width / 5.5,
                    decoration: BoxDecoration(
                        color: const Color(0xffF2F4F9),
                        borderRadius: BorderRadius.circular(10)),
                    child: Center(
                      child: FadeInImage(
                          placeholder:
                              const AssetImage("assets/images/loading2.gif"),
                          image: NetworkImage(image)),
                    )),
                SizedBox(width: Get.width / 30),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: Get.height * 0.01),
                    Text(title,
                        style: TextStyle(
                          fontSize: Get.height / 55,
                          fontFamily: 'Gilroy_Bold',
                          color: titleColor,
                        )),
                    SizedBox(
                      width: Get.width * 0.50,
                      child: Text(adress,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: Get.height / 65,
                              fontFamily: 'Gilroy_Medium',
                              color: Colors.grey)),
                    ),
                  ],
                ),
                const Spacer(),
                radio
              ],
            ),
          ),
        ),
      );
    });
  }

  void openCheckout() async {
    var username = getData.read("UserLogin")["name"] ?? "";
    var mobile = getData.read("UserLogin")["mobile"] ?? "";
    var email = getData.read("UserLogin")["email"] ?? "";
    var options = {
      'key': razorpaykey,
      'amount': totalPayment * 100,
      'name': username,
      'description': "",
      'timeout': 300,
      'prefill': {'contact': mobile, 'email': email},
    };
    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error: e');
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    getpackagePurchase(response.paymentId);
    subscribeController.price = "";
    showToastMessage("Payment Successfully");
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print(
        'Error Response: ${"ERROR: " + response.code.toString() + " - " + response.message!}');
    showToastMessage(response.message!);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    showToastMessage(response.walletName!);
  }

  final _formKey = GlobalKey<FormState>();
  var numberController = TextEditingController();
  final _paymentCard = PaymentCardCreated();
  var _autoValidateMode = AutovalidateMode.disabled;
  bool isloading = false;

  final _card = PaymentCardCreated();
  stripePayment() {
    return showModalBottomSheet(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      backgroundColor: notifire.getbgcolor,
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
          return SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Ink(
                child: Column(
                  children: [
                    SizedBox(height: Get.height / 45),
                    Center(
                      child: Container(
                        height: Get.height / 85,
                        width: Get.width / 5,
                        decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.4),
                            borderRadius:
                                const BorderRadius.all(Radius.circular(20))),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          SizedBox(height: Get.height * 0.03),
                          Text("Add Your payment information".tr,
                              style: TextStyle(
                                  color: notifire.getwhiteblackcolor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  letterSpacing: 0.5)),
                          SizedBox(height: Get.height * 0.02),
                          Form(
                            key: _formKey,
                            autovalidateMode: _autoValidateMode,
                            child: Column(
                              children: [
                                const SizedBox(height: 16),
                                TextFormField(
                                  style: TextStyle(
                                      color: notifire.getwhiteblackcolor),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(19),
                                    CardNumberInputFormatter()
                                  ],
                                  controller: numberController,
                                  onSaved: (String? value) {
                                    _paymentCard.number =
                                        CardUtils.getCleanedNumber(value!);

                                    CardTypee cardType =
                                        CardUtils.getCardTypeFrmNumber(
                                            _paymentCard.number.toString());
                                    setState(() {
                                      _card.name = cardType.toString();
                                      _paymentCard.type = cardType;
                                    });
                                  },
                                  onChanged: (val) {
                                    CardTypee cardType =
                                        CardUtils.getCardTypeFrmNumber(val);
                                    setState(() {
                                      _card.name = cardType.toString();
                                      _paymentCard.type = cardType;
                                    });
                                  },
                                  validator: CardUtils.validateCardNum,
                                  decoration: InputDecoration(
                                    prefixIcon: SizedBox(
                                      height: 10,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                          horizontal: 6,
                                        ),
                                        child: CardUtils.getCardIcon(
                                          _paymentCard.type,
                                        ),
                                      ),
                                    ),
                                    focusedErrorBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: buttonColor,
                                      ),
                                    ),
                                    errorBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: buttonColor,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: buttonColor,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: buttonColor,
                                      ),
                                    ),
                                    hintText:
                                        "What number is written on card?".tr,
                                    hintStyle: TextStyle(color: Colors.grey),
                                    labelStyle: TextStyle(color: Colors.grey),
                                    labelText: "Number".tr,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Flexible(
                                      flex: 4,
                                      child: TextFormField(
                                        style: TextStyle(color: Colors.grey),
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(4),
                                        ],
                                        decoration: InputDecoration(
                                            prefixIcon: SizedBox(
                                              height: 10,
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 14),
                                                child: Image.asset(
                                                  'assets/images/card_cvv.png',
                                                  width: 6,
                                                  color: buttonColor,
                                                ),
                                              ),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: buttonColor,
                                              ),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: buttonColor,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: buttonColor,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                                borderSide: BorderSide(
                                                    color: buttonColor)),
                                            hintText:
                                                "Number behind the card".tr,
                                            hintStyle:
                                                TextStyle(color: Colors.grey),
                                            labelStyle:
                                                TextStyle(color: Colors.grey),
                                            labelText: 'CVV'),
                                        validator: CardUtils.validateCVV,
                                        keyboardType: TextInputType.number,
                                        onSaved: (value) {
                                          _paymentCard.cvv = int.parse(value!);
                                        },
                                      ),
                                    ),
                                    SizedBox(width: Get.width * 0.03),
                                    Flexible(
                                      flex: 4,
                                      child: TextFormField(
                                        style: TextStyle(color: Colors.black),
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(4),
                                          CardMonthInputFormatter()
                                        ],
                                        decoration: InputDecoration(
                                          prefixIcon: SizedBox(
                                            height: 10,
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 14),
                                              child: Image.asset(
                                                'assets/images/calender.png',
                                                width: 10,
                                                color: buttonColor,
                                              ),
                                            ),
                                          ),
                                          errorBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: buttonColor,
                                            ),
                                          ),
                                          focusedErrorBorder:
                                              OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: buttonColor,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: buttonColor,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: buttonColor,
                                            ),
                                          ),
                                          hintText: 'MM/YY',
                                          hintStyle:
                                              TextStyle(color: Colors.black),
                                          labelStyle:
                                              TextStyle(color: Colors.grey),
                                          labelText: "Expiry Date".tr,
                                        ),
                                        validator: CardUtils.validateDate,
                                        keyboardType: TextInputType.number,
                                        onSaved: (value) {
                                          List<int> expiryDate =
                                              CardUtils.getExpiryDate(value!);
                                          _paymentCard.month = expiryDate[0];
                                          _paymentCard.year = expiryDate[1];
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: Get.height * 0.055),
                                Container(
                                  alignment: Alignment.center,
                                  child: SizedBox(
                                    width: Get.width,
                                    child: CupertinoButton(
                                      onPressed: () {
                                        _validateInputs();
                                      },
                                      color: buttonColor,
                                      child: Text(
                                        "Pay ${currency}${AppFormater.formatAmount(totalPayment)}",
                                        style: TextStyle(fontSize: 17.0),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: Get.height * 0.065),
                              ],
                            ),
                          )
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
          );
        });
      },
    );
  }

  void _validateInputs() {
    final FormState form = _formKey.currentState!;
    if (!form.validate()) {
      setState(() {
        _autoValidateMode = AutovalidateMode.always;
        // Start validating on every change.
      });
      showToastMessage("Please fix the errors in red before submitting.".tr);
    } else {
      var username = getData.read("UserLogin")["name"] ?? "";
      var email = getData.read("UserLogin")["email"] ?? "";
      _paymentCard.name = username;
      _paymentCard.email = email;
      _paymentCard.amount = totalPayment.toString();
      form.save();

      Get.to(() => StripePaymentWeb(
              url:
                  'stripe/index.php?name=${_paymentCard.name}&email=${_paymentCard.email}&cardno=${_paymentCard.number}&cvc=${_paymentCard.cvv}&amt=${_paymentCard.amount}&mm=${_paymentCard.month}&yyyy=${_paymentCard.year}'))!
          .then((otid) {
        Get.back();
        //! order Api call
        if (otid != null) {
          getpackagePurchase(otid);
          subscribeController.price = "";
          showToastMessage("Payment Successfully");
        }
      });

      showToastMessage("Payment card is valid".tr);
    }
  }

  String _getReference() {
    var platform = (Platform.isIOS) ? 'iOS' : 'Android';
    final thisDate = DateTime.now().millisecondsSinceEpoch;
    return 'ChargedFrom${platform}_$thisDate';
  }

  chargeCard(int amount, String email) async {}

  getpackagePurchase(String? otid) {
    subscribeController.packagePurchaseApi(
        otid: otid, pName: paymenttital, walAmt: walletValue.toString());
  }
}
