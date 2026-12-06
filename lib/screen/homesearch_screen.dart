// ignore_for_file: prefer_const_constructors, sort_child_properties_last, prefer_const_literals_to_create_immutables, prefer_is_empty, unnecessary_brace_in_string_interps, avoid_print

import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/controller/homepage_controller.dart';
import 'package:opendoors/controller/property_filter_controller.dart';
import 'package:opendoors/controller/search_controller.dart';
import 'package:opendoors/model/fontfamily_model.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/screen/home_screen.dart';
import 'package:opendoors/screen/property_filter_screen.dart';
import 'package:opendoors/utils/Colors.dart';
import 'package:opendoors/utils/Dark_lightmode.dart';
import 'package:opendoors/utils/fast_spinner.dart';
import 'package:opendoors/utils/formaters.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Api/data_store.dart';

class HomeSearchScreen extends StatefulWidget {
  const HomeSearchScreen({super.key});

  @override
  State<HomeSearchScreen> createState() => _HomeSearchScreenState();
}

class _HomeSearchScreenState extends State<HomeSearchScreen> {
  Timer? _searchDebounce;
  SearchPropertyController searchController = Get.find();

  HomePageController homePageController = Get.find();
  final SearchFilterController filterController =
      Get.put(SearchFilterController());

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
    if (searchController.search.text.trim().isEmpty &&
        !filterController.hasActiveFilters) {
      searchController.searchText = "";
      searchController.searchData = [];
      searchController.homesearchData?.searchPropety = [];
    } else {
      searchController.searchText = searchController.search.text.trim();
    }
    // searchController.getSearchData(countryId: getData.read("countryId"));
    filterController.getAmenity(countryId: getData.read("countryId"));
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _runFilteredSearch() => searchController.getSearchData(
        countryId: getData.read("countryId"),
        rooms: filterController.selectedRooms.value,
        facility: filterController.selectedAmenitiesIds,
        facilityNames: filterController.selectedAmenities.toList(),
        minPrice: filterController.effectiveMinPrice,
        maxPrice: filterController.effectiveMaxPrice,
        propertyTypeId: filterController.selectedPropertyTypeId.value,
        propertyTypeName: filterController.selectedPropertyTypeName.value,
      );

  @override
  Widget build(BuildContext context) {
    notifire = Provider.of<ColorNotifire>(context, listen: true);
    return Scaffold(
      backgroundColor: notifire.getfevAndSearch,
      body: GetBuilder<SearchPropertyController>(builder: (context) {
        final searchResults =
            searchController.homesearchData?.searchPropety ?? const [];
        final isSearchView = searchController.hasExecutedSearch;
        return SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 10,
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      searchController.search.text = "";
                      searchController.searchData = [];
                      Get.back();
                    },
                    child: Container(
                      height: 50,
                      width: 50,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.arrow_back,
                        color: notifire.getwhiteblackcolor,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            width: Get.size.width,
                            margin: EdgeInsets.symmetric(horizontal: 10),
                            child: Padding(
                              padding: const EdgeInsets.only(left: 7, right: 8),
                              child: TextField(
                                controller: searchController.search,
                                cursorColor: Colors.black,
                                textInputAction: TextInputAction.search,
                                style: TextStyle(
                                  fontSize: 18,
                                  color: notifire.getwhiteblackcolor,
                                  fontFamily: FontFamily.gilroyMedium,
                                ),
                                onSubmitted: (value) {
                                  _searchDebounce?.cancel();
                                  _runFilteredSearch();
                                },
                                onChanged: (value) {
                                  _searchDebounce?.cancel();
                                  searchController.changeValueUpdate(value);
                                  if (value.trim().isEmpty) {
                                    searchController.searchData = [];
                                    searchController
                                        .homesearchData?.searchPropety = [];
                                    return;
                                  }
                                  _searchDebounce = Timer(
                                    const Duration(milliseconds: 350),
                                    _runFilteredSearch,
                                  );
                                },
                                decoration: InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 10),
                                  border: InputBorder.none,
                                  hintText: "Search...".tr,
                                  hintStyle: TextStyle(
                                    fontFamily: FontFamily.gilroyMedium,
                                    color: notifire.getlightblack,
                                  ),
                                  suffixIcon: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Image.asset(
                                      "assets/images/SearchHomescreen.png",
                                      height: 10,
                                      width: 10,
                                      fit: BoxFit.cover,
                                      color: notifire.getlightblack,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            decoration: BoxDecoration(
                              color: notifire.getblackwhitecolor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        filterWidget(),
                        SizedBox(
                          width: 20,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isSearchView) _buildSearchSummary(searchResults.length),
              isSearchView
                  ? searchController.isLoading
                      ? Expanded(
                          child: Center(
                            child: FastSpinner(color: Darkblue),
                          ),
                        )
                      : searchResults.isNotEmpty
                          ? Expanded(
                              child: ListView.builder(
                                itemCount: searchResults.length,
                                itemBuilder: (context, index) {
                                  final property = searchResults[index];
                                  return InkWell(
                                    onTap: () async {
                                      setState(() {
                                        homePageController.rate =
                                            property.rate ?? "0";
                                      });
                                      homePageController
                                          .chnageObjectIndex(index);
                                      Get.toNamed(Routes.viewDataScreen,
                                          arguments: {"id": property.id});
                                    },
                                    child: Container(
                                      height: 140,
                                      margin: EdgeInsets.all(10),
                                      child: Row(
                                        children: [
                                          Stack(
                                            children: [
                                              Container(
                                                height: 140,
                                                width: 130,
                                                margin: EdgeInsets.all(10),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(15),
                                                  child:
                                                      FadeInImage.assetNetwork(
                                                    fadeInCurve:
                                                        Curves.easeInCirc,
                                                    placeholder:
                                                        "assets/images/ezgif.com-crop.gif",
                                                    height: 140,
                                                    imageErrorBuilder: (context,
                                                        error, stackTrace) {
                                                      return Center(
                                                        child: Image.asset(
                                                          "assets/images/emty.gif",
                                                          fit: BoxFit.cover,
                                                          height: Get.height,
                                                        ),
                                                      );
                                                    },
                                                    image:
                                                        "${Config.imageUrl}${property.image ?? ""}",
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(15),
                                                ),
                                              ),
                                              property.buyorrent == "1"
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
                                                              margin:
                                                                  const EdgeInsets
                                                                      .fromLTRB(
                                                                      0,
                                                                      0,
                                                                      3,
                                                                      0),
                                                              child:
                                                                  Image.asset(
                                                                "assets/images/Rating.png",
                                                                height: 12,
                                                                width: 12,
                                                              ),
                                                            ),
                                                            Text(
                                                              property.rate ??
                                                                  "0",
                                                              style: TextStyle(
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
                                                          color:
                                                              Color(0xFFedeeef),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(15),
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
                                              //           Alignment.center,
                                              //       child: Text(
                                              //         "BOOK".tr,
                                              //         // "BUY".tr,
                                              //         style: TextStyle(
                                              //             color: blueColor,
                                              //             fontWeight:
                                              //                 FontWeight
                                              //                     .w600),
                                              //       ),
                                              //       decoration:
                                              //           BoxDecoration(
                                              //         color:
                                              //             Color(0xFFedeeef),
                                              //         borderRadius:
                                              //             BorderRadius
                                              //                 .circular(15),
                                              //       ),
                                              //     ),
                                              //   ),
                                            ],
                                          ),
                                          SizedBox(
                                            width: 8,
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        property.title ?? "",
                                                        maxLines: 2,
                                                        style: TextStyle(
                                                          fontSize: 17,
                                                          fontFamily: FontFamily
                                                              .gilroyBold,
                                                          color: notifire
                                                              .getwhiteblackcolor,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                SizedBox(height: 5),
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        property.city ?? "",
                                                        maxLines: 1,
                                                        style: TextStyle(
                                                          color: notifire
                                                              .getgreycolor,
                                                          fontFamily: FontFamily
                                                              .gilroyMedium,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                    ),
                                                    SizedBox(
                                                      width: 10,
                                                    ),
                                                  ],
                                                ),
                                                SizedBox(
                                                  height: 5,
                                                ),
                                                Row(
                                                  children: [
                                                    Text(
                                                      "${currency}${AppFormater.formatAmount(double.tryParse(property.price ?? "0") ?? 0)}",
                                                      // "${currency}${searchController.homesearchData!.searchPropety![index].price}",
                                                      style: TextStyle(
                                                        fontSize: 17,
                                                        fontFamily: FontFamily
                                                            .gilroyBold,
                                                        color: blueColor,
                                                      ),
                                                    ),
                                                    property.buyorrent == "1"
                                                        ? Text(
                                                            "/night".tr,
                                                            style: TextStyle(
                                                              color: notifire
                                                                  .getgreycolor,
                                                              fontFamily: FontFamily
                                                                  .gilroyMedium,
                                                            ),
                                                          )
                                                        : SizedBox(),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      decoration: BoxDecoration(
                                        color: notifire.getblackwhitecolor,
                                        borderRadius: BorderRadius.circular(15),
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
                                        "assets/images/Door Icon.png"),
                                    height: 110,
                                    width: 110,
                                  ),
                                  SizedBox(
                                    height: 20,
                                  ),
                                  Center(
                                    child: SizedBox(
                                      width: Get.width * 0.80,
                                      child: Text(
                                        "Sorry, Search Data Not Found".tr,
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
                            )
                  : showFeaturedList(),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSearchSummary(int resultCount) {
    final criteria = <String>[
      if (searchController.activeLocation.isNotEmpty)
        searchController.activeLocation,
      if (searchController.activePropertyTypeName?.isNotEmpty == true)
        searchController.activePropertyTypeName!,
      if (searchController.activeRooms != null)
        '${searchController.activeRooms} bedroom${searchController.activeRooms == 1 ? '' : 's'}',
      ...searchController.activeAmenities,
      if ((searchController.activeMinPrice ?? 0) > 0)
        'From $currency${AppFormater.formatAmount(searchController.activeMinPrice!.toDouble())}',
      if ((searchController.activeMaxPrice ?? 0) > 0)
        'Up to $currency${AppFormater.formatAmount(searchController.activeMaxPrice!.toDouble())}',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$resultCount ${resultCount == 1 ? 'property' : 'properties'} found',
            style: TextStyle(
              fontSize: 17,
              fontFamily: FontFamily.gilroyBold,
              color: notifire.getwhiteblackcolor,
            ),
          ),
          if (criteria.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: criteria
                  .map(
                    (item) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Darkblue.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        item,
                        style: TextStyle(
                          color: notifire.getwhiteblackcolor,
                          fontFamily: FontFamily.gilroyMedium,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget filterWidget() {
    notifire = Provider.of<ColorNotifire>(context, listen: true);
    final isDark = notifire.isDark;
    return Obx(() => Stack(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: filterController.hasActiveFilters
                    ? Colors.transparent
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: filterController.hasActiveFilters
                        ? isDark
                            ? Colors.grey[800]!
                            : Colors.grey[300]!
                        : isDark
                            ? Colors.grey[800]!
                            : Colors.grey[300]!),
              ),
              child: IconButton(
                style: IconButton.styleFrom(
                  padding: EdgeInsets.all(0),
                ),
                icon: Icon(
                  Icons.filter_list_outlined,
                  color: filterController.hasActiveFilters
                      ? Colors.grey[600]
                      : Colors.grey[600],
                ),
                onPressed: () => _showFilterBottomSheet(context),
              ),
            ),
            if (filterController.hasActiveFilters)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: blueColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ));
  }

  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FilterBottomSheet(),
    );
  }

  Widget showFeaturedList() {
    return Expanded(
      child: homePageController
              .homeDatatInfo!.homeData!.featuredProperty!.isNotEmpty
          ? ListView.builder(
              itemCount: homePageController
                  .homeDatatInfo?.homeData!.featuredProperty!.length,
              itemBuilder: (context, index) {
                return InkWell(
                  onTap: () async {
                    setState(() {
                      homePageController.rate = homePageController.homeDatatInfo
                              ?.homeData!.featuredProperty![index].rate ??
                          "";
                    });
                    homePageController.chnageObjectIndex(index);
                    Get.toNamed(Routes.viewDataScreen, arguments: {
                      "id": homePageController
                          .homeDatatInfo?.homeData!.featuredProperty![index].id
                    });
                  },
                  child: Container(
                    height: 140,
                    margin: EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            Container(
                              height: 140,
                              width: 130,
                              margin: EdgeInsets.all(10),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: FadeInImage.assetNetwork(
                                  fadeInCurve: Curves.easeInCirc,
                                  placeholder:
                                      "assets/images/ezgif.com-crop.gif",
                                  height: 140,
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
                                      "${Config.imageUrl}${homePageController.homeDatatInfo?.homeData!.featuredProperty![index].image ?? ""}",
                                  fit: BoxFit.cover,
                                ),
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            homePageController.homeDatatInfo?.homeData!
                                        .featuredProperty![index].buyorrent ==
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
                                              height: 12,
                                              width: 12,
                                            ),
                                          ),
                                          Text(
                                            homePageController
                                                    .homeDatatInfo
                                                    ?.homeData!
                                                    .featuredProperty![index]
                                                    .rate ??
                                                "",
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
                          ],
                        ),
                        SizedBox(
                          width: 8,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      homePageController
                                              .homeDatatInfo
                                              ?.homeData!
                                              .featuredProperty![index]
                                              .title ??
                                          "",
                                      maxLines: 2,
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontFamily: FontFamily.gilroyBold,
                                        color: notifire.getwhiteblackcolor,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 20,
                                  ),
                                ],
                              ),
                              SizedBox(height: 5),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      homePageController
                                              .homeDatatInfo
                                              ?.homeData!
                                              .featuredProperty![index]
                                              .city ??
                                          "",
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: notifire.getgreycolor,
                                        fontFamily: FontFamily.gilroyMedium,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 10,
                                  ),
                                ],
                              ),
                              SizedBox(height: 5),
                              Row(
                                children: [
                                  Text(
                                    "${currency}${AppFormater.formatAmount(double.tryParse(homePageController.homeDatatInfo?.homeData!.featuredProperty![index].price ?? "0") ?? 0)}",
                                    // "${currency}${homePageController.homeDatatInfo?.homeData!.featuredProperty![index].price ?? ""}",
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontFamily: FontFamily.gilroyBold,
                                      color: blueColor,
                                    ),
                                  ),
                                  Text(
                                    "/night".tr,
                                    style: TextStyle(
                                      color: notifire.getgreycolor,
                                      fontFamily: FontFamily.gilroyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    decoration: BoxDecoration(
                      color: notifire.getblackwhitecolor,
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                );
              },
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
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
  }
}
