import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:opendoors/controller/bookrealestate_controller.dart';
import 'package:opendoors/controller/homepage_controller.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class _HomeController extends GetxController implements HomePageController {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.put<HomePageController>(_HomeController());
  });
  tearDown(Get.reset);

  test('calendar selection stores one night and preserves API date strings',
      () {
    final controller = BookrealEstateController();
    controller.onSelectionChanged(DateRangePickerSelectionChangedArgs(
        PickerDateRange(DateTime(2026, 12, 24), DateTime(2026, 12, 25))));
    expect(controller.days.length, 1);
    expect(controller.visible, isTrue);
    expect(controller.check_in, '2026-12-24');
    expect(controller.check_out, '2026-12-25');
  });

  test('clearing a selection removes the old nights and API dates', () {
    final controller = BookrealEstateController();
    controller.onSelectionChanged(DateRangePickerSelectionChangedArgs(
        PickerDateRange(DateTime(2026, 12, 31), DateTime(2027, 1, 2))));
    controller.cleanDate();
    expect(controller.days, isEmpty);
    expect(controller.check_in, isEmpty);
    expect(controller.check_out, isEmpty);
    expect(controller.visible, isFalse);
  });

  test('an incomplete selection cannot reuse nights from a previous stay', () {
    final controller = BookrealEstateController();
    controller.onSelectionChanged(DateRangePickerSelectionChangedArgs(
        PickerDateRange(DateTime(2026, 12, 24), DateTime(2026, 12, 26))));
    controller.onSelectionChanged(DateRangePickerSelectionChangedArgs(
        PickerDateRange(DateTime(2026, 12, 27), null)));
    expect(controller.days, isEmpty);
    expect(controller.check_out, isEmpty);
    expect(controller.visible, isFalse);
  });
}
