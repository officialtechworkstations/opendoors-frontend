// ignore_for_file: prefer_const_constructors, sort_child_properties_last, prefer_const_literals_to_create_immutables

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:opendoors/controller/bookingdetails_controller.dart';
import 'package:opendoors/controller/booking_controller.dart';
import 'package:opendoors/controller/enquiry_controller.dart';
import 'package:opendoors/controller/notification_controller.dart';
import 'package:opendoors/model/fontfamily_model.dart';
import 'package:opendoors/model/notification_info.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/utils/Colors.dart';
import 'package:opendoors/utils/Dark_lightmode.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:opendoors/utils/fast_spinner.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  NotificationController notificationController = Get.find();
  BookingDetailsController bookingDetailsController = Get.find();
  BookingController hostBookingController = Get.find();
  EnquiryController enquiryController = Get.find();
  String? _openingNotificationId;

  Future<void> _openNotification(NotificationDatum notification) async {
    if (_openingNotificationId != null) return;
    if (notification.isEnquiryNotification) {
      await enquiryController.enquiryListApi();
      if (!mounted) return;
      Get.toNamed(
        Routes.enquiryScreen,
        arguments: {
          'enquiry_id': notification.enquiryId,
          'prop_id': notification.propertyId,
        },
      );
      return;
    }
    if (!notification.isBookingNotification) return;
    final bookingId = notification.resolvedBookingId;
    if (bookingId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This booking reference is unavailable.')),
      );
      return;
    }

    setState(() => _openingNotificationId = notification.id);
    final isHostBooking = notification.type?.toLowerCase() == 'booking' &&
        (notification.title?.toLowerCase().contains('new booking') ?? false);
    if (isHostBooking) {
      await hostBookingController.getBookingDetails(bookId: bookingId);
    } else {
      await bookingDetailsController.getbookingDetails(bookId: bookingId);
    }
    if (!mounted) return;
    setState(() => _openingNotificationId = null);

    if (isHostBooking &&
        hostBookingController.proDetailsInfo?.bookdetails == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load this booking.')),
      );
      return;
    }
    if (!isHostBooking &&
        bookingDetailsController.bookDetailsInfo?.bookdetails == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load this booking.')),
      );
      return;
    }
    Get.toNamed(
      isHostBooking ? Routes.eReceiptProScreen : Routes.eReceiptScreen,
      arguments: const {"Completed": "Active"},
    );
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
    return Scaffold(
      backgroundColor: notifire.getbgcolor,
      appBar: AppBar(
        backgroundColor: notifire.getbgcolor,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            Get.back();
          },
          icon: Icon(
            Icons.arrow_back,
            color: notifire.getwhiteblackcolor,
          ),
        ),
        title: Text(
          "Notifications".tr,
          style: TextStyle(
            fontSize: 17,
            fontFamily: FontFamily.gilroyBold,
            color: notifire.getwhiteblackcolor,
          ),
        ),
      ),
      body: GetBuilder<NotificationController>(builder: (context) {
        return Column(
          children: [
            Expanded(
              child: notificationController.isLoading
                  ? notificationController
                          .notificationInfo!.notificationData!.isNotEmpty
                      ? ListView.builder(
                          itemCount: notificationController
                              .notificationInfo?.notificationData!.length,
                          itemBuilder: (context, index) {
                            final notification = notificationController
                                .notificationInfo!.notificationData![index];
                            return Padding(
                              padding: EdgeInsets.all(10),
                              child: Material(
                                color: notifire.getblackwhitecolor,
                                borderRadius: BorderRadius.circular(15),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  onTap: () => _openNotification(notification),
                                  leading: Container(
                                    height: 60,
                                    width: 60,
                                    padding: EdgeInsets.all(15),
                                    child: Image.asset(
                                      "assets/images/Notification1.png",
                                      color: blueColor,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFeef4ff),
                                    ),
                                  ),
                                  title: Text(
                                    notification.title ?? "",
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontFamily: FontFamily.gilroyBold,
                                      color: notifire.getwhiteblackcolor,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (notification
                                              .description?.isNotEmpty ==
                                          true)
                                        Text(
                                          notification.description!,
                                          style: TextStyle(
                                            color: notifire.getgreycolor,
                                            fontFamily: FontFamily.gilroyMedium,
                                          ),
                                        ),
                                      Text(
                                        "${notification.datetime ?? ""}",
                                        style: TextStyle(
                                          color: notifire.getgreycolor,
                                          fontFamily: FontFamily.gilroyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing:
                                      _openingNotificationId == notification.id
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : notification.isNavigable
                                              ? const Icon(Icons.chevron_right)
                                              : null,
                                ),
                              ),
                            );
                          },
                        )
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 30),
                                child: Image.asset(
                                  "assets/images/Door Icon.png",
                                  height: 120,
                                  width: 120,
                                ),
                              ),
                              SizedBox(
                                height: 20,
                              ),
                              Text(
                                "We'll let you know when we\nget news for you"
                                    .tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: notifire.getgreycolor,
                                  fontFamily: FontFamily.gilroyBold,
                                ),
                              )
                            ],
                          ),
                        )
                  : Center(
                      child: FastSpinner(
                        color: Darkblue,
                      ),
                    ),
            ),
          ],
        );
      }),
    );
  }
}
