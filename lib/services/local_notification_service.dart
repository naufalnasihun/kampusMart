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
      await _plugin.initialize(initSettings);
      // Minta izin notifikasi untuk Android 13+.
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _initialized = true;
    } catch (e) {
      // Di environment web / test, inisialisasi bisa gagal — abaikan.
      _initialized = false;
    }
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
