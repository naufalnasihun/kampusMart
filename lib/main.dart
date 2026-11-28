import 'package:flutter/material.dart';
import 'core/storage.dart';
import 'app_store.dart';
import 'widgets/app_theme.dart';
import 'features/splash/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorage.init();
  AppStore.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nongkrongin Univ',
      theme: AppTheme.light(),
      home: const SplashPage(),
    );
  }
}
