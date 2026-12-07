import 'package:flutter/material.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/ui.dart';
import '../../services/auth_service.dart';
import '../../core/constants.dart';
import '../../login_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final namaC = TextEditingController(), emailC = TextEditingController(), passC = TextEditingController(), confirmC = TextEditingController(), nimC = TextEditingController(), kelasC = TextEditingController();
  bool hide1 = true, hide2 = true, loading = false;
  String selectedRole = 'customer';
  String? errorText;
  final _auth = AuthService();

  final List<Map<String, String>> roles = [
    {'label': 'Mahasiswa', 'value': 'customer'},
    {'label': 'Admin', 'value': 'admin'},
    {'label': 'Kasir', 'value': 'kasir'},
  ];

  @override
  void dispose() {
    for (final c in [namaC, emailC, passC, confirmC, nimC, kelasC]) {
      c.dispose();
    }
    super.dispose();
  }

  double get strength {
    final p = passC.text;
    if (p.isEmpty) return 0;
    double s = 0;
    if (p.length >= 8) {
      s += 0.35;
    } else if (p.length >= 6) {
      s += 0.15;
    }
    if (RegExp(r'[A-Z]').hasMatch(p)) {
      s += 0.2;
    }
    if (RegExp(r'[0-9]').hasMatch(p)) {
      s += 0.2;
    }
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) {
      s += 0.15;
    }
    return s.clamp(0, 1);
  }

  String get label {
    if (strength == 0) return '—';
    if (strength < 0.4) return 'Lemah';
    if (strength < 0.7) return 'Sedang';
    return 'Kuat';
  }

  Color get col {
    if (strength < 0.4) return AppTheme.error;
    if (strength < 0.7) return AppTheme.warning;
    return AppTheme.success;
  }

  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { loading = true; errorText = null; });
    try {
      await _auth.register(
        nama: namaC.text.trim(),
        email: emailC.text.trim(),
        nim: nimC.text.trim(),
        password: passC.text,
        role: selectedRole,
        kelas: kelasC.text.trim(),
      );

      if (!mounted) return;
      showSuccess(context, 'Akun berhasil dibuat — silakan login.');

      // Redirect ke login page
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
      }
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '').trim();
      setState(() => errorText = msg);
      showError(context, msg);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: const Text('Daftar Akun'), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context))),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(children: [
                              Container(width: 44, height: 44, decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 22)),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Buat Akun Baru', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.ink)), Text('Civitas UNHASY — isi NIM & kelas', style: TextStyle(color: AppTheme.muted, fontSize: 12))])),
                            ]),
                            const SizedBox(height: 18),
                            if (errorText != null) ...[
                              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFECACA))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.error_outline_rounded, size: 18, color: AppTheme.error), const SizedBox(width: 8), Expanded(child: Text(errorText!, style: const TextStyle(color: AppTheme.error, fontSize: 12.5, height: 1.3)))])),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(controller: namaC, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Nama lengkap', prefixIcon: Icon(Icons.person_outline_rounded)), validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : (v.trim().length < 3 ? 'Minimal 3 karakter' : null)),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: selectedRole,
                              decoration: const InputDecoration(labelText: 'Role / Jabatan', prefixIcon: Icon(Icons.badge_outlined)),
                              items: roles.map((r) => DropdownMenuItem(value: r['value'], child: Text(r['label']!))).toList(),
                              onChanged: (v) => setState(() => selectedRole = v!),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(controller: emailC, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Email', hintText: 'nama@unhasy.ac.id', prefixIcon: Icon(Icons.mail_outline_rounded)), validator: (v) { if (v==null||v.trim().isEmpty) return 'Wajib diisi'; if(!v.contains('@')) return 'Email tidak valid'; return null; }),
                            const SizedBox(height: 12),
                            Row(children: [
                              Expanded(child: TextFormField(controller: nimC, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'NIM', prefixIcon: Icon(Icons.badge_outlined)), validator: (v)=> v==null||v.trim().isEmpty?'Wajib diisi':null)),
                              const SizedBox(width: 12),
                              Expanded(child: TextFormField(controller: kelasC, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Kelas', hintText: 'TI-3A', prefixIcon: Icon(Icons.class_rounded)), validator: (v)=> v==null||v.trim().isEmpty?'Wajib diisi':null)),
                            ]),
                            const SizedBox(height: 12),
                            TextFormField(controller: passC, obscureText: hide1, onChanged: (_)=>setState((){}), textInputAction: TextInputAction.next, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline_rounded), suffixIcon: IconButton(icon: Icon(hide1?Icons.visibility_off_rounded:Icons.visibility_rounded, size:20), onPressed: ()=>setState(()=>hide1=!hide1))), validator: (v)=> v==null||v.length<6?'Minimal 6 karakter':null),
                            const SizedBox(height: 8),
                            Row(children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(999), child: LinearProgressIndicator(value: strength==0?0.04:strength, minHeight: 6, backgroundColor: const Color(0xFFE2E8F0), valueColor: AlwaysStoppedAnimation(col)))), const SizedBox(width: 10), Text(label, style: TextStyle(fontSize:12, fontWeight:FontWeight.w700, color: col))]),
                            const SizedBox(height: 12),
                            TextFormField(controller: confirmC, obscureText: hide2, textInputAction: TextInputAction.done, decoration: InputDecoration(labelText: 'Konfirmasi password', prefixIcon: const Icon(Icons.lock_reset_rounded), suffixIcon: IconButton(icon: Icon(hide2?Icons.visibility_off_rounded:Icons.visibility_rounded, size:20), onPressed: ()=>setState(()=>hide2=!hide2))), validator: (v){ if(v==null||v.isEmpty) return 'Wajib diisi'; if(v!=passC.text) return 'Tidak cocok'; return null; }),
                            const SizedBox(height: 16),
                            SizedBox(height: 48, child: FilledButton(onPressed: loading?null:submit, child: loading? const SizedBox(width:20,height:20, child:CircularProgressIndicator(color:Colors.white, strokeWidth:2.4)): const Text('Daftar'))),
                            const SizedBox(height: 10),
                            Text(
                              ApiConfig.useMock
                                  ? 'Mode demo lokal: akun disimpan di browser/perangkat ini. Di web Flutter (Chrome), gunakan port sama setiap run (contoh: --web-port=52882) dan jangan clear site data, kalau tidak akun tidak kebaca.'
                                  : 'Akun disimpan di MySQL backend. Daftar lalu login.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11, color: AppTheme.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
