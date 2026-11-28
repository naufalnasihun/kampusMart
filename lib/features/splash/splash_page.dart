import 'package:flutter/material.dart';
import '../../widgets/app_theme.dart';
import '../../login_page.dart';
import '../../app_models.dart';
import '../../app_store.dart';
import '../../core/storage.dart';
import '../../customer/customer_shell.dart';
import '../../kasir/kasir_shell.dart';
import '../../admin/admin_shell.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // Wait untuk storage initialize
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (!mounted) return;

    final token = AppStorage.token;
    final userJson = AppStorage.userJson;

    if (token != null && userJson != null) {
      // Session ada, restore user
      try {
        final id = userJson['id']?.toString() ?? '';
        final nama = userJson['name'] ?? userJson['nama'] ?? '';
        final email = userJson['email'] ?? '';
        final role = userJson['role'] ?? 'customer';
        final nim = userJson['nim'] ?? '';
        final kelas = userJson['kelas'];

        final roleEnum = _parseRole(role);
        
        final user = AppUser(
          id: id,
          nama: nama,
          email: email,
          password: '',
          role: roleEnum,
          identitas: nim,
          kelas: kelas,
        );

        AppStore.currentUser = user;

        if (!mounted) return;
        
        // Route ke dashboard sesuai role
        Widget dest;
        switch (roleEnum) {
          case UserRole.admin:
            dest = const AdminShell();
            break;
          case UserRole.kasir:
            dest = const KasirShell();
            break;
          case UserRole.customer:
            dest = const CustomerShell();
            break;
        }

        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => dest));
      } catch (e) {
        // Token invalid, go to login
        if (mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
        }
      }
    } else {
      // No session, go to login
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
      }
    }
  }

  UserRole _parseRole(String role) {
    final s = role.toString().toLowerCase();
    if (s.contains('admin')) return UserRole.admin;
    if (s.contains('kasir') || s.contains('cashier')) return UserRole.kasir;
    return UserRole.customer;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/logo_unhasy.png', height: 120, width: 120, fit: BoxFit.contain),
                const SizedBox(height: 20),
                const Text('Nongkrongin Univ', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.4)),
                const SizedBox(height: 6),
                Text('Kantin Kampus • Pesan • Ambil', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5, fontWeight: FontWeight.w500)),
                const SizedBox(height: 28),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(color: Colors.white.withValues(alpha: 0.9), strokeWidth: 2.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
