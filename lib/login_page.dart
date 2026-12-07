import 'package:flutter/material.dart';
import 'widgets/app_theme.dart';
import 'widgets/ui.dart';
import 'app_models.dart';
import 'app_store.dart';
import 'services/auth_service.dart';
import 'features/auth/register_page.dart';
import 'features/auth/forgot_password_page.dart';
import 'admin/admin_shell.dart';
import 'customer/customer_shell.dart';
import 'kasir/kasir_shell.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final nimEmailC = TextEditingController();
  final passC = TextEditingController();
  bool hide = true;
  bool loading = false;
  String? errorText;
  final _auth = AuthService();

  @override
  void dispose() {
    nimEmailC.dispose();
    passC.dispose();
    super.dispose();
  }

  String _cleanError(Object e) => e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();

  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { loading = true; errorText = null; });
    try {
      final user = await _auth.login(email: nimEmailC.text.trim(), password: passC.text);
      if (!mounted) return;
      // Ambil data server setelah login. Kegagalan sinkron tidak membatalkan login,
      // tetapi diberitahukan agar UI tidak terlihat sukses sepenuhnya.
      try {
        await AppStore.syncFromApi();
      } catch (e) {
        if (mounted) showError(context, 'Login berhasil, tetapi data gagal dimuat: ${_cleanError(e)}');
      }
      if (!mounted) return;
      showSuccess(context, 'Halo ${user.nama} — ${roleLabel(user.role)}');
      
      Widget dest;
      switch (user.role) {
        case UserRole.admin: dest = const AdminShell(); break;
        case UserRole.kasir: dest = const KasirShell(); break;
        case UserRole.customer: dest = const CustomerShell(); break;
      }
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => dest));
    } catch (e) {
      final raw = e.toString().replaceAll('Exception: ', '').trim();
      final msg = (raw.contains('http') || raw.contains('Client') || raw.contains('fetch')) ? 'Email/NIM atau password salah.' : raw;
      setState(() => errorText = msg.isEmpty ? 'Email/NIM atau password salah.' : msg);
      showError(context, errorText!);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 900;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    Widget logoHeader() {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: AppTheme.primary.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 6))],
            ),
            child: Image.asset('assets/logo_unhasy.png', height: 72, width: 72, fit: BoxFit.contain),
          ),
          const SizedBox(height: 14),
          Text('Nongkrongin Univ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: AppTheme.ink, letterSpacing: -0.4)),
          const SizedBox(height: 4),
          Text('Kantin Kampus • Pesan • Ambil', style: TextStyle(fontSize: 12.5, color: AppTheme.muted, fontWeight: FontWeight.w500)),
        ],
      );
    }

    Widget formCard() {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppTheme.line)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              logoHeader(),
              const SizedBox(height: 18),
              Text('Masuk Akun', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.ink, letterSpacing: -0.4)),
              const SizedBox(height: 6),
              Text('Pesan makanan kantin lebih cepat. Ambil langsung di kantin — tanpa antri panjang.', style: TextStyle(color: AppTheme.muted, fontSize: 12.5, height: 1.55)),
              const SizedBox(height: 16),
              if (errorText != null) ...[
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: Color(0xFFFECACA))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.error_outline_rounded, size: 18, color: AppTheme.error), const SizedBox(width: 8), Expanded(child: Text(errorText!, style: const TextStyle(color: AppTheme.error, fontSize: 12.5, height: 1.3)))])),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: nimEmailC,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                decoration: const InputDecoration(labelText: 'Email/akun pengguna', hintText: 'Masukkan email/NIM/username yang terdaftar', prefixIcon: Icon(Icons.person_outline_rounded, size: 20)),
                validator: (v){ if(v==null||v.trim().isEmpty) return 'Email/NIM/username wajib diisi'; return null; },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: passC,
                obscureText: hide,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(tooltip: hide?'Tampilkan':'Sembunyikan', icon: Icon(hide?Icons.visibility_off_rounded:Icons.visibility_rounded, size:20), onPressed: ()=>setState(()=>hide=!hide)),
                ),
                validator: (v){ if(v==null||v.isEmpty) return 'Password wajib diisi'; if(v.length<4) return 'Minimal 4 karakter'; return null; },
              ),
              const SizedBox(height: 4),
              Align(alignment: Alignment.centerRight, child: TextButton(style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal:8), tapTargetSize: MaterialTapTargetSize.shrinkWrap), onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> const ForgotPasswordPage())), child: const Text('Lupa password?', style: TextStyle(fontSize:12.5)))),
              const SizedBox(height: 8),
              SizedBox(height: 48, child: FilledButton(onPressed: loading?null:submit, child: loading? const SizedBox(width:20,height:20, child: CircularProgressIndicator(color: Colors.white, strokeWidth:2.4)) : const Text('Masuk', style: TextStyle(fontSize:14.5, fontWeight: FontWeight.w800)))),
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width:28,height:28, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.info_outline_rounded, size:16, color: AppTheme.primary)),
                const SizedBox(width:10),
                Expanded(child: Text('Khusus civitas UNHASY. Pesanan diambil langsung di kantin. Belum ada pembayaran online.', style: TextStyle(fontSize:11.5, color: AppTheme.ink, height:1.4))),
              ])),
              const SizedBox(height: 10),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
                Text('Belum punya akun?', style: TextStyle(color: AppTheme.muted, fontSize:12.5)),
                TextButton(style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal:6)), onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> const RegisterPage())), child: const Text('Daftar', style: TextStyle(fontWeight:FontWeight.w700, fontSize:12.5))),
                Text('•', style: TextStyle(color: AppTheme.muted)),
                TextButton(style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal:6)), onPressed: ()=> showInfo(context, 'Hubungi Admin untuk pembuatan akun.'), child: const Text('Hubungi Admin', style: TextStyle(fontWeight:FontWeight.w700, fontSize:12.5))),
              ]),
            ]),
          ),
        ),
      );
    }

    Widget pill(IconData icon, String label) {
      return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha:0.16), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withValues(alpha:0.18))), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 13, color: Colors.white), const SizedBox(width: 6), Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11))]));
    }

    Widget heroCard() {
      return Container(
        decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1E40AF), Color(0xFF1D4ED8), Color(0xFF3B82F6)]), borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.all(28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.white.withValues(alpha:0.18), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 30)),
          const SizedBox(height: 22),
          const Text('Nongkrongin Univ', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 8),
          Text('Kantin kampus yang lebih cepat: pesan dari mana saja, ambil langsung di kantin.', style: TextStyle(color: Colors.white.withValues(alpha:0.9), fontSize: 13.5, height: 1.6)),
          const SizedBox(height: 24),
          Wrap(spacing: 8, runSpacing: 8, children: [
            pill(Icons.flash_on_rounded, 'Tanpa antri'),
            pill(Icons.schedule_rounded, 'Estimasi siap'),
            pill(Icons.receipt_long_rounded, 'Riwayat pesanan'),
          ]),
        ]),
      );
    }

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: formCard()),
                  const SizedBox(width: 20),
                  Expanded(child: heroCard()),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            formCard(),
            const SizedBox(height: 16),
            heroCard(),
            const SizedBox(height: 12),
            Center(child: Text('© 2026 Nongkrongin Univ • UNHASY', style: TextStyle(color: AppTheme.muted, fontSize:11, fontWeight: FontWeight.w500))),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }
}

