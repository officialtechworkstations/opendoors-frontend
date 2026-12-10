import 'dart:io';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:opendoors/Api/api_http.dart' as http;
import 'package:opendoors/Api/auth_session.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opendoors/utils/app_logger.dart';

class AuthService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> singInAndStoreData({
    required String email,
    required String uid,
    required String proPicPath,
  }) async {
    try {
      await _storeProfile(email: email, uid: uid, proPicPath: proPicPath);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Auth',
        'Firebase chat profile synchronization failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> singUpAndStore({
    required String email,
    required String uid,
    required String proPicPath,
  }) async {
    try {
      await _storeProfile(email: email, uid: uid, proPicPath: proPicPath);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Auth',
        'Firebase chat account creation failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _storeProfile({
    required String email,
    required String uid,
    required String proPicPath,
  }) async {
    final apiToken = AuthSession.accessToken;
    if (apiToken == null) {
      throw const AuthSessionException(
          'Sign in is required before connecting chat.');
    }

    final firebaseTokenResponse = await http.post(
      Uri.parse(Config.path + Config.firebaseToken),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({}),
    );
    if (firebaseTokenResponse.statusCode != 200) {
      throw AuthSessionException(
        'Unable to authenticate chat (HTTP ${firebaseTokenResponse.statusCode}).',
      );
    }
    final tokenData =
        jsonDecode(firebaseTokenResponse.body) as Map<String, dynamic>;
    final customToken = tokenData['firebase_token']?.toString();
    if (customToken == null || customToken.isEmpty) {
      throw const AuthSessionException(
          'The chat authentication response did not include a Firebase token.');
    }
    if (tokenData['firebase_uid']?.toString() != uid.toString()) {
      throw const AuthSessionException(
          'The Firebase identity does not match the backend account.');
    }
    await FirebaseAuth.instance.signInWithCustomToken(customToken);

    final currentUserId = getData.read('UserLogin')?['id']?.toString();
    if (currentUserId == null || currentUserId != uid.toString()) {
      throw const AuthSessionException(
          'The chat identity does not match the signed-in account.');
    }

    final token = await _getPushToken();
    final profile = <String, dynamic>{
      "uid": uid,
      "name": email,
      "isOnline": false,
      "pro_pic": proPicPath,
    };
    if (token?.isNotEmpty == true) {
      profile["token"] = token;
    }
    await _firestore
        .collection("opendoors_users")
        .doc(uid)
        .set(profile, SetOptions(merge: true));
    AppLogger.debug(
      'Auth',
      'Firebase chat profile synchronized',
      data: {
        'user_id': uid,
        'has_push_token': token?.isNotEmpty == true,
      },
    );
  }

  Future<String?> _getPushToken() async {
    final messaging = FirebaseMessaging.instance;

    if (Platform.isIOS) {
      const attempts = 20;
      for (var attempt = 1; attempt <= attempts; attempt++) {
        final apnsToken = await messaging.getAPNSToken();
        if (apnsToken?.isNotEmpty == true) break;

        if (attempt == attempts) {
          AppLogger.warning(
            'Auth',
            'APNS token unavailable; chat profile will sync without a push token',
          );
          return null;
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }

    return messaging.getToken();
  }
}
