// ignore_for_file: avoid_print, prefer_interpolation_to_compose_strings, prefer_if_null_operators

import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/model/homesearchmodel.dart';
import 'package:opendoors/model/search_info.dart';
import 'package:http/http.dart' as http;

class SearchPropertyController extends GetxController implements GetxService {
  int _requestVersion = 0;
  TextEditingController search = TextEditingController();

  List<SearchInfo> searchData = [];
  bool isLoading = false;
  bool hasExecutedSearch = false;

  String activeLocation = '';
  int? activeRooms;
  int? activeMinPrice;
  int? activeMaxPrice;
  String? activePropertyTypeId;
  String? activePropertyTypeName;
  List<String> activeAmenities = [];

  String searchText = "";

  changeValueUpdate(String value) async {
    searchText = value;
    await Future.delayed(const Duration(milliseconds: 100));
    update();
  }

  HomesearchModel? homesearchData;
  Future getSearchData(
      {String? countryId,
      List<String>? facility,
      List<String>? facilityNames,
      int? price,
      int? rooms,
      int? minPrice,
      int? maxPrice,
      String? propertyTypeId,
      String? propertyTypeName}) async {
    final requestVersion = ++_requestVersion;
    hasExecutedSearch = true;
    final location = search.text.trim();
    activeLocation = location;
    activeRooms = rooms;
    activeMinPrice = minPrice;
    activeMaxPrice = maxPrice;
    activePropertyTypeId = propertyTypeId;
    activePropertyTypeName =
        propertyTypeName ?? _propertyTypeLabel(propertyTypeId);
    activeAmenities = List.unmodifiable(facilityNames ?? const []);
    isLoading = true;
    update();
    try {
      // List<dynamic>? savedAmenities = getData.read('selected_amenities');
      // getData.read('selected_budget');

      Map map = {
        "keyword": location.split(',').first.trim(),
        "uid": getData.read("UserLogin")?["id"]?.toString() ?? "0",
        "country_id": countryId ?? getData.read('countryId')?.toString() ?? '1',
        "facility": facility ?? [],
        "price": price ?? 0,
        "rooms": rooms ?? 0,
        "min_price": minPrice ?? 0,
        "max_price": maxPrice ?? 0,
        "ptype": propertyTypeId ?? "",
      };
      print("$map");

      Uri uri = Uri.parse(Config.path + Config.searchApi);
      print("uri {$uri}");

      var response = await http.post(
        uri,
        body: jsonEncode(map),
        headers: {'Content-Type': 'application/json'},
      );
      if (requestVersion != _requestVersion) return;
      log("response::::::::::::::::: {${response.body}}");

      if (response.statusCode == 200) {
        //  var result = response.body; // Already parsed
        // var result = jsonDecode(response.body);
        // var res = json.decode(response.body);
        // var result;
        // if (response.body is String) {
        //   result = jsonDecode(response.body);
        // } else {
        //   result = response.body; // Already parsed
        // }
        // log(res);
        homesearchData = homesearchModelFromJson(response.body);
        final serverResults = homesearchData?.searchPropety ?? [];
        final filteredResults = await _applyAllFilters(
          serverResults,
          keyword: location,
          propertyTypeId: propertyTypeId,
          rooms: rooms,
          minPrice: minPrice,
          maxPrice: maxPrice,
          facilityNames: facilityNames ?? const [],
        );
        if (requestVersion != _requestVersion) return;
        homesearchData?.searchPropety = filteredResults;
        final d = searchIFromJson(response.body);
        // log(homesearchData!.searchPropety!.first.toString());
        // for (var element in result["search_propety"]) {
        //   searchData.add(SearchInfo.fromJson(element));
        // }
        if (d.searchInfos != null && d.searchInfos!.isNotEmpty) {
          searchData = [...d.searchInfos!];
        }
        update();
      }
    } catch (e) {
      if (requestVersion != _requestVersion) return;
      print("RRRRRRR");
      print(e.toString());
    } finally {
      if (requestVersion == _requestVersion) {
        isLoading = false;
        update();
      }
    }
  }

  Future<List<SearchPropety>> _applyAllFilters(
    List<SearchPropety> properties, {
    required String keyword,
    required String? propertyTypeId,
    required int? rooms,
    required int? minPrice,
    required int? maxPrice,
    required List<String> facilityNames,
  }) async {
    final primaryLocation = keyword.split(',').first.trim().toLowerCase();
    final candidates = properties.where((property) {
      if (propertyTypeId?.isNotEmpty == true &&
          property.propertyType != propertyTypeId) {
        return false;
      }

      if (primaryLocation.isNotEmpty) {
        final searchable = [property.title, property.city, property.address]
            .whereType<String>()
            .join(' ')
            .toLowerCase();
        if (!searchable.contains(primaryLocation)) return false;
      }

      final propertyPrice = double.tryParse(property.price ?? '');
      if ((minPrice ?? 0) > 0 &&
          (propertyPrice == null || propertyPrice < minPrice!)) {
        return false;
      }
      if ((maxPrice ?? 0) > 0 &&
          (propertyPrice == null || propertyPrice > maxPrice!)) {
        return false;
      }
      return true;
    }).toList();

    final requiresDetails = (rooms ?? 0) > 0 || facilityNames.isNotEmpty;
    if (!requiresDetails || candidates.isEmpty) return candidates;

    final matches = await Future.wait(candidates.map((property) async {
      final details = await _loadFilterDetails(property.id);
      if (details == null) return null;

      if ((rooms ?? 0) > 0 && details.beds != rooms) return null;
      final availableAmenities = details.facilities.map(_normalize).toSet();
      final hasEveryAmenity =
          facilityNames.map(_normalize).every(availableAmenities.contains);
      return hasEveryAmenity ? property : null;
    }));
    return matches.whereType<SearchPropety>().toList();
  }

  Future<_SearchFilterDetails?> _loadFilterDetails(String? propertyId) async {
    if (propertyId?.isNotEmpty != true) return null;
    try {
      final response = await http.post(
        Uri.parse(Config.path + Config.propertyDetails),
        body: jsonEncode({
          'pro_id': propertyId,
          'uid': getData.read('UserLogin')?['id']?.toString() ?? '0',
        }),
      );
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      final property = json['propetydetails'];
      if (property is! Map) return null;
      final facilities = json['facility'];
      return _SearchFilterDetails(
        beds: int.tryParse(property['beds']?.toString() ?? ''),
        facilities: facilities is List
            ? facilities
                .whereType<Map>()
                .map((item) => item['title']?.toString() ?? '')
                .where((name) => name.isNotEmpty)
                .toList()
            : const [],
      );
    } catch (_) {
      return null;
    }
  }

  String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  String? _propertyTypeLabel(String? id) => const {
        '1': 'House',
        '2': 'Flat',
        '3': 'Bungalow',
        '4': 'Self Contained',
      }[id];
}

class _SearchFilterDetails {
  const _SearchFilterDetails({required this.beds, required this.facilities});

  final int? beds;
  final List<String> facilities;
}
