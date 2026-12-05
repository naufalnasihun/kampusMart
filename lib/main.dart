import 'package:flutter/material.dart';
import 'core/storage.dart';
import 'core/theme_controller.dart';
import 'app_store.dart';
import 'widgets/app_theme.dart';
import 'features/splash/splash_page.dart';
import 'services/local_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorage.init();
  AppStore.load();
  await AppStore.syncFromApi();
  ThemeController.instance.load();
  await LocalNotificationService.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.instance,
      builder: (context, dark, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Nongkrongin Univ',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: const SplashPage(),
      ),
    );
  }
}
