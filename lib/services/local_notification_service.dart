import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../core/constants.dart';

/// Service untuk notifikasi lokal (pengganti push notification).
/// Menggunakan `flutter_local_notifications` untuk menampilkan notifikasi
/// saat ada perubahan status pesanan atau notifikasi penting lainnya.
class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  int _idCounter = 0;

  Future<void> init() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    try {
      // Batasi waktu inisialisasi: pada sebagian device, memanggil plugin ini
      // bisa menggantung (mis. dialog izin Android 13+). Timeout memastikan
      // proses startup aplikasi tidak ikut macet.
      await _plugin
          .initialize(initSettings)
          .timeout(const Duration(seconds: 5));
      _initialized = true;
    } catch (e) {
      // Di environment web / test, inisialisasi bisa gagal / timeout — abaikan.
      _initialized = false;
    }

    if (!_initialized) return;

    // Minta izin notifikasi untuk Android 13+ di background; tidak boleh
    // menahan startup maupun memicu exception yang menggagalkan aplikasi.
    unawaited(
      _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission()
          .catchError((_) => false),
    );
  }

  /// Tampilkan notifikasi lokal.
  Future<void> show({required String title, required String body, String? payload}) async {
    if (!_initialized || ApiConfig.useMock) return;
    final id = DateTime.now().millisecondsSinceEpoch % 2147483647;
    _idCounter = (_idCounter + 1) % 10000;

    const androidDetails = AndroidNotificationDetails(
      'nongkrongin_channel',
      'Notifikasi Nongkrongin',
      channelDescription: 'Notifikasi pesanan & sistem Nongkrongin Univ',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    try {
      await _plugin.show(id, title, body, details, payload: payload);
    } catch (_) {
      // Abaikan error di platform yang tidak didukung (mis. web).
    }
  }
}
