import 'package:flutter/material.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/ui.dart';
import '../../services/auth_service.dart';
import '../../core/constants.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _auth = AuthService();
  int step = 1; // 1: email, 2: code+password, 3: success
  final emailC = TextEditingController();
  final codeC = TextEditingController();
  final passC = TextEditingController();
  final confirmC = TextEditingController();
  bool hide1 = true, hide2 = true, loading = false;
  String? errorText;

  @override
  void dispose() {
    emailC.dispose();
    codeC.dispose();
    passC.dispose();
    confirmC.dispose();
    super.dispose();
  }

  Future<void> requestCode() async {
    if (emailC.text.trim().isEmpty || !emailC.text.contains('@')) {
      setState(() => errorText = 'Email tidak valid.');
      return;
    }
    setState(() { loading = true; errorText = null; });
    try {
      await _auth.forgotPassword(email: emailC.text.trim());
      if (mounted) {
        setState(() { step = 2; loading = false; });
        showSuccess(context, 'Code dikirim ke email. Cek inbox/spam.');
      }
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '').trim();
      if (!mounted) return;
      setState(() => errorText = msg);
      showError(context, msg);
      setState(() => loading = false);
    }
  }

  Future<void> resetPass() async {
    if (codeC.text.trim().isEmpty || passC.text.isEmpty || confirmC.text.isEmpty) {
      setState(() => errorText = 'Semua field wajib diisi.');
      return;
    }
    if (passC.text.length < 6) {
      setState(() => errorText = 'Password minimal 6 karakter.');
      return;
    }
    if (passC.text != confirmC.text) {
      setState(() => errorText = 'Password tidak cocok.');
      return;
    }
    setState(() { loading = true; errorText = null; });
    try {
      await _auth.resetPassword(
        email: emailC.text.trim(),
        code: codeC.text.trim(),
        newPassword: passC.text,
      );
      if (mounted) {
        setState(() => step = 3);
        showSuccess(context, 'Password berhasil direset. Silakan login.');
      }
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '').trim();
      if (!mounted) return;
      setState(() => errorText = msg);
      showError(context, msg);
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: const Text('Lupa Password'), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (step == 1) ...[
                        Row(children: [
                          Container(width: 44, height: 44, decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.mail_outline_rounded, color: Colors.white, size: 22)),
                          const SizedBox(width: 12),
                          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Reset Password', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.ink)), Text('Masukkan email untuk menerima code', style: TextStyle(color: AppTheme.muted, fontSize: 12))])),
                        ]),
                        const SizedBox(height: 18),
                        if (errorText != null) ...[
                          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFECACA))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.error_outline_rounded, size: 18, color: AppTheme.error), const SizedBox(width: 8), Expanded(child: Text(errorText!, style: const TextStyle(color: AppTheme.error, fontSize: 12.5, height: 1.3)))])),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: emailC,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'Email', hintText: 'nama@unhasy.ac.id', prefixIcon: Icon(Icons.mail_outline_rounded)),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(height: 48, child: FilledButton(onPressed: loading ? null : requestCode, child: loading ? const SizedBox(width:20,height:20, child:CircularProgressIndicator(color:Colors.white, strokeWidth:2.4)) : const Text('Kirim Code'))),
                      ] else if (step == 2) ...[
                        Row(children: [
                          Container(width: 44, height: 44, decoration: BoxDecoration(color: AppTheme.success, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 22)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Verifikasi Code', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.ink)), Text('Code dikirim ke ${emailC.text}${ApiConfig.useMock ? ' • kode demo: 123456' : ''}', style: const TextStyle(color: AppTheme.muted, fontSize: 12))])),
                        ]),
                        const SizedBox(height: 18),
                        if (errorText != null) ...[
                          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFECACA))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.error_outline_rounded, size: 18, color: AppTheme.error), const SizedBox(width: 8), Expanded(child: Text(errorText!, style: const TextStyle(color: AppTheme.error, fontSize: 12.5, height: 1.3)))])),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: codeC,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(labelText: 'Code', hintText: '6 digit dari email', prefixIcon: Icon(Icons.vpn_key_rounded)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: passC,
                          obscureText: hide1,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Password baru',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(icon: Icon(hide1?Icons.visibility_off_rounded:Icons.visibility_rounded, size:20), onPressed: ()=>setState(()=>hide1=!hide1)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: confirmC,
                          obscureText: hide2,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            labelText: 'Konfirmasi password',
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            suffixIcon: IconButton(icon: Icon(hide2?Icons.visibility_off_rounded:Icons.visibility_rounded, size:20), onPressed: ()=>setState(()=>hide2=!hide2)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(height: 48, child: FilledButton(onPressed: loading ? null : resetPass, child: loading ? const SizedBox(width:20,height:20, child:CircularProgressIndicator(color:Colors.white, strokeWidth:2.4)) : const Text('Reset Password'))),
                      ] else ...[
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 64, height: 64, decoration: BoxDecoration(color: AppTheme.success, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.check_rounded, color: Colors.white, size: 40)),
                              const SizedBox(height: 16),
                              const Text('Password berhasil direset', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                              const SizedBox(height: 6),
                              const Text('Silakan login dengan password baru.', style: TextStyle(fontSize: 13, color: AppTheme.muted)),
                              const SizedBox(height: 20),
                              SizedBox(height: 48, child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Kembali ke Login'))),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
