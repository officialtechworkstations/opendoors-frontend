// ignore_for_file: prefer_const_constructors, use_key_in_widget_constructors, prefer_const_literals_to_create_immutables

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/controller/homepage_controller.dart';
import 'package:opendoors/controller/login_controller.dart';
import 'package:opendoors/controller/selectcountry_controller.dart';
import 'package:opendoors/model/appbaner_model.dart';
import 'package:opendoors/model/fontfamily_model.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/screen/login_screen.dart';
import 'package:opendoors/screen/widgets/social_auth_section.dart';
import 'package:opendoors/utils/Colors.dart';
import 'package:opendoors/utils/Custom_widget.dart';
import 'package:opendoors/utils/Dark_lightmode.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controller/search_controller.dart';
import 'home_screen.dart';

class OnBordingScreen extends StatefulWidget {
  const OnBordingScreen({super.key});

  @override
  State<OnBordingScreen> createState() => _OnBordingScreenState();
}

class _OnBordingScreenState extends State<OnBordingScreen> {
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    getStorage();
    selectCountryController.getCountryApi().then((value) {
      for (int a = 0;
          a < selectCountryController.countryInfo!.countryData!.length;
          a++) {
        if (selectCountryController.countryInfo?.countryData![a].dCon == "1") {
          setState(() {
            countrySelected = a;
          });
        }
      }
    });
  }

  Future getStorage() async {
    await Permission.storage.request();
  }

  Future getLocation() async {
    final permission = await Permission.location.request();
    // LocationPermission permission;
    // permission = await Geolocator.checkPermission();
    // permission = await Geolocator.requestPermission();
    if (permission.isDenied) {
      lat = 0.0;
      long = 0.0;
    } else {}
  }

  int selectIndex = 0;

  HomePageController homePageController = Get.find();
  SearchPropertyController searchController = Get.find();
  SelectCountryController selectCountryController = Get.find();
  LoginController loginController = Get.find();
  String? socialLoadingProvider;

  int countrySelected = 0;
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
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      itemCount: appbaner.length,
                      physics: BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        return Container(
                          margin: EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            image: DecorationImage(
                              image: AssetImage(appbaner[index].image),
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                      onPageChanged: (value) {
                        setState(() {
                          selectIndex = value;
                        });
                      },
                    ),
                  ),
                  SizedBox(
                    height: 25,
                    width: Get.size.width,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...List.generate(appbaner.length, (index) {
                          return Indicator(
                            isActive: selectIndex == index ? true : false,
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "The Perfect choice for".tr,
                  style: TextStyle(
                    fontSize: 22,
                    fontFamily: FontFamily.gilroyBold,
                    color: notifire.getwhiteblackcolor,
                  ),
                ),
                Text(
                  "your future".tr,
                  style: TextStyle(
                    fontSize: 22,
                    fontFamily: FontFamily.gilroyBold,
                    color: notifire.getwhiteblackcolor,
                  ),
                ),
                SizedBox(
                  height: 20,
                ),
                Button(
                  Width: Get.size.width,
                  buttoncolor: Darkblue,
                  // buttontext: "Login With Email".tr,
                  buttontext: "Login With Phone Number".tr,
                  onclick: () {
                    Get.to(LoginScreen());
                    save('isLoginBack', false);
                  },
                ),
                SizedBox(
                  height: 10,
                ),
                SocialAuthSection(
                  notifire: notifire,
                  loadingProvider: socialLoadingProvider,
                  onGoogleTap: () => _startSocialSignIn("google"),
                  onAppleTap: () => _startSocialSignIn("apple"),
                ),
                GestButton(
                  Width: Get.size.width,
                  height: 50,
                  buttoncolor: notifire.getboxcolor,
                  margin: EdgeInsets.only(top: 15, left: 30, right: 30),
                  buttontext: "Continue as a Guest".tr,
                  onclick: () {
                    setState(() {
                      save(
                          "countryId",
                          selectCountryController.countryInfo
                                  ?.countryData![countrySelected].id ??
                              "");
                      save(
                          "countryName",
                          selectCountryController.countryInfo
                                  ?.countryData![countrySelected].title ??
                              "");
                    });
                    selectCountryController.changeCountryIndex(countrySelected);
                    homePageController.getHomeDataApi(
                        countryId: getData.read("countryId"));

                    searchController.getSearchData(
                        countryId: getData.read("countryId"));
                    homePageController
                        .getCatWiseData(
                            countryId: getData.read("countryId"), cId: "0")
                        .then(
                      (value) {
                        Get.offAndToNamed(Routes.bottoBarScreen);
                      },
                    );
                    save('isLoginBack', true);
                  },
                  style: TextStyle(
                    fontFamily: FontFamily.gilroyBold,
                    color: notifire.getwhiteblackcolor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(
                  height: 15,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?".tr,
                      style: TextStyle(
                        fontFamily: FontFamily.gilroyMedium,
                        color: notifire.getgreycolor,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        Get.toNamed(Routes.signUpScreen);
                      },
                      child: Text(
                        " Sign Up".tr,
                        style: TextStyle(
                          color: blueColor,
                          fontFamily: FontFamily.gilroyBold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 20,
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Future<void> _startSocialSignIn(String provider) async {
    setState(() => socialLoadingProvider = provider);
    try {
      final socialAuth = provider == "google"
          ? await loginController.signUpWithGoogle()
          : await loginController.signUpWithApple();
      if (socialAuth == null || !mounted) return;

      final response = await loginController.loginWithSocial(
        socialAuth.provider,
        socialAuth.token,
        context,
        email: socialAuth.email,
        name: socialAuth.name,
      );
      if (!mounted) return;
      if (response?["Result"] == "true") {
        _saveSelectedCountry();
        await homePageController.getHomeDataApi(
            countryId: getData.read("countryId"));
        Get.offAllNamed(Routes.bottoBarScreen);
      } else if (response?["ResponseCode"]?.toString() == "404") {
        showToastMessage(
          "No account found for this ${provider.capitalizeFirst} account. Please sign up."
              .tr,
        );
      } else {
        showToastMessage(response?["ResponseMsg"] ??
            "Unable to continue with ${provider.capitalizeFirst}.");
      }
    } catch (_) {
      showToastMessage("Unable to continue with ${provider.capitalizeFirst}.");
    } finally {
      if (mounted) setState(() => socialLoadingProvider = null);
    }
  }

  void _saveSelectedCountry() {
    final countries = selectCountryController.countryInfo?.countryData;
    if (countries == null || countries.isEmpty) return;
    final selected = countries[countrySelected.clamp(0, countries.length - 1)];
    save("countryId", selected.id ?? "");
    save("countryName", selected.title ?? "");
    selectCountryController.changeCountryIndex(countrySelected);
  }
}

class Indicator extends StatelessWidget {
  final bool isActive;
  const Indicator({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Container(
        height: 10,
        width: 10,
        decoration: BoxDecoration(
          color: isActive ? Darkblue : Colors.grey,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
