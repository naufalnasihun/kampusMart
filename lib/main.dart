import 'dart:async';

import 'package:flutter/material.dart';
import 'core/storage.dart';
import 'core/theme_controller.dart';
import 'app_store.dart';
import 'splash_screen.dart';
import 'widgets/app_theme.dart';
import 'services/local_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // PENTING: jangan pernah memblokir `runApp()` dengan operasi plugin yang bisa
  // lambat/macet. Di Android 12+ sistem menampilkan splash bawaan (ikon aplikasi)
  // selama Flutter belum menggambar frame pertama; bila inisialisasi menggantung
  // sebelum `runApp()`, aplikasi tampak "stuck di gambar" selamanya.
  //
  // Karena itu tiap langkah dibatasi waktu (timeout) dan kegagalannya diabaikan.
  try {
    await AppStorage.init().timeout(const Duration(seconds: 6));
  } catch (_) {
    // Storage lambat/tidak tersedia: lanjut tanpa data tersimpan agar UI tetap muncul.
  }

  AppStore.load();
  ThemeController.instance.load();

  runApp(const MyApp());

  // Notifikasi diinisialisasi SETELAH UI tampil (tidak boleh menahan startup).
  unawaited(LocalNotificationService.instance.init());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.instance,
      builder: (context, dark, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Nongkrongin_Univ',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: const SplashScreen(),
      ),
    );
  }
}
