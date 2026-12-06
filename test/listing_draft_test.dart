import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/controller/addproperties_controller.dart';
import 'package:opendoors/controller/listofproperti_controller.dart';

class _ListingController extends GetxController
    implements ListOfPropertiController {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory storage;
  setUpAll(() async {
    storage = await Directory.systemTemp.createTemp('opendoors-draft-test-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => storage.path,
    );
    await GetStorage.init();
  });
  setUp(() async {
    Get.testMode = true;
    Get.put<ListOfPropertiController>(_ListingController());
    await getData.erase();
    await getData.write('UserLogin', {'id': 'host-1'});
  });
  tearDown(Get.reset);
  tearDownAll(() async {
    await storage.delete(recursive: true);
  });

  test(
      'failed publication snapshot restores details, photos, and existing property ID',
      () async {
    final original = AddPropertiesController();
    original.pTitle.text = 'Example apartment';
    original.pAddress.text = 'Agungi, Lekki, Lagos';
    original.pPrice.text = '50,000';
    original.totalBeds.text = '2';
    original.pType = '4';
    original.selectedIndexes = ['1', '3'];
    original.imagePaths
        .addAll(['/expired-cache/cover.jpg', '/expired-cache/extra.jpg']);
    original.base64Images.addAll(['Y292ZXI=', 'ZXh0cmE=']);
    original.createdPropertyId = '123';
    original.getCurrentLatAndLong(6.43, 3.51);
    await original.saveDraft();
    original.emptyAllDetails();

    final recovered = AddPropertiesController();
    expect(await recovered.restoreDraft(), isTrue);
    expect(recovered.pTitle.text, 'Example apartment');
    expect(recovered.pAddress.text, 'Agungi, Lekki, Lagos');
    expect(recovered.pPrice.text, '50,000');
    expect(recovered.totalBeds.text, '2');
    expect(recovered.pType, '4');
    expect(recovered.selectedIndexes, ['1', '3']);
    expect(recovered.base64Images, ['Y292ZXI=', 'ZXh0cmE=']);
    expect(recovered.base64Image, 'Y292ZXI=');
    expect(recovered.createdPropertyId, '123');
    expect(recovered.lat, 6.43);
    expect(recovered.long, 3.51);
  });

  test('another signed-in host cannot restore the previous host draft',
      () async {
    final original = AddPropertiesController();
    original.pTitle.text = 'Private draft';
    await original.saveDraft();
    await getData.write('UserLogin', {'id': 'host-2'});
    final otherHost = AddPropertiesController();
    expect(await otherHost.restoreDraft(), isFalse);
    expect(otherHost.pTitle.text, isEmpty);
  });
}
