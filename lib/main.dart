// ignore_for_file: avoid_print

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/firebase/auth_service.dart';
import 'package:opendoors/firebase/chat_screen.dart';
import 'package:opendoors/model/routes_helper.dart';
import 'package:opendoors/screen/home_screen.dart';
import 'package:opendoors/utils/Colors.dart';
import 'package:opendoors/utils/Dark_lightmode.dart';
import 'package:opendoors/utils/localstring.dart';
import 'package:opendoors/utils/property_deep_links.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'helpar/get_di.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await GetStorage.init();
  await di.init();

  PropertyDeepLinks.instance.start();

  runApp(const MyApp());
  unawaited(_initializeMessagingAfterLaunch());
}

Future<void> _initializeMessagingAfterLaunch() async {
  try {
    await initializeNotifications();
    await loadFCM();
    listenFCM();
    await requestPermission();
    await initOneSignal();
  } catch (error) {
    debugPrint('Notification initialization failed: $error');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ColorNotifire()),
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            splashColor: Colors.transparent,
            hoverColor: Colors.transparent,
            highlightColor: Colors.transparent,
            dividerColor: Colors.transparent,
            primaryColor: Darkblue,
            useMaterial3: false,
            fontFamily: "Gilroy"),
        initialRoute: Routes.initial,
        translations: LocaleString(),
        locale: const Locale('en_US', 'en_US'),
        getPages: getPages,
      ),
    );
  }
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

Future<void> initOneSignal() async {
  // Set log level for debugging
  OneSignal.Debug.setLogLevel(OSLogLevel.verbose);

  // Initialize with your App ID
  OneSignal.initialize(Config.oneSignel);

  // Request permission
  final permission = await OneSignal.Notifications.requestPermission(true);
  print("Signal permission:- $permission");

  // IMPORTANT: Wait a bit for OneSignal to fully initialize
  await Future.delayed(const Duration(seconds: 2));

  // Now you can safely get subscription ID
  final subscriptionId = OneSignal.User.pushSubscription.id;
  print("OneSignal Subscription ID: $subscriptionId");

  OneSignal.Notifications.addClickListener((event) {
    final data = event.notification.additionalData;
    if (data != null) {
      unawaited(routeNotificationData(
        data,
        title: event.notification.title,
      ));
    }
  });

  // // Add user tags after initialization
  // if (getData.read("UserLogin") != null) {
  //   OneSignal.User.addTags({"user_id": getData.read("UserLogin")["id"]});
  // }

  // Setup listeners
  // setupNotificationListeners();
}
