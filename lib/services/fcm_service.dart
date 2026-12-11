import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Handler top-level untuk pesan yang masuk saat aplikasi di background.
@pragma('vm:entry-point')
Future<void> fcmBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background: ${message.messageId}');
}

class FcmService {
  FcmService._();
  static final instance = FcmService._();

  static const topik = 'semua_karyawan';
  static const _channel = AndroidNotificationChannel(
    'hr_notifikasi',
    'Notifikasi HR',
    description: 'Notifikasi dari Aplikasi HR',
    importance: Importance.high,
  );

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _lokal =
      FlutterLocalNotificationsPlugin();
  bool _sudahInit = false;

  Future<void> init() async {
    if (_sudahInit) return;
    _sudahInit = true;

    await _fcm.requestPermission();
    await _lokal.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        debugPrint('Notifikasi lokal dibuka: ${response.payload}');
      },
    );
    await _lokal
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('FCM diterima saat aplikasi terbuka: ${message.messageId}');
      unawaited(_tampilkan(message));
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_dibuka);
    final awal = await _fcm.getInitialMessage();
    if (awal != null) _dibuka(awal);

    try {
      await _fcm.subscribeToTopic(topik);
    } on FirebaseException catch (e) {
      debugPrint('Gagal berlangganan topic FCM: ${e.message ?? e.code}');
    }
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) _simpanTokenDiLatar();
    });
    _fcm.onTokenRefresh.listen((_) {
      _simpanTokenDiLatar();
    });
  }

  void _simpanTokenDiLatar() {
    unawaited(() async {
      try {
        await simpanToken();
      } on FirebaseException catch (e) {
        debugPrint('Gagal menyimpan token FCM: ${e.message ?? e.code}');
      }
    }());
  }

  /// Ambil token FCM dan simpan milik user saat ini di Firestore.
  Future<String?> simpanToken() async {
    final token = await _fcm.getToken();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || token == null) return token;
    await FirebaseFirestore.instance.collection('fcm_tokens').doc(uid).set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return token;
  }

  Future<void> _tampilkan(RemoteMessage message) async {
    final notifikasi = message.notification;
    if (notifikasi == null) {
      debugPrint('Pesan FCM tidak memiliki payload notifikasi.');
      return;
    }
    await _lokal.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: notifikasi.title,
      body: notifikasi.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: message.data['tipe'] as String?,
    );
  }

  void _dibuka(RemoteMessage message) {
    debugPrint('Notifikasi FCM dibuka, data: ${message.data}');
  }

  Future<void> logout() async {
    await _fcm.unsubscribeFromTopic(topik);
    await _fcm.deleteToken();
  }
}
