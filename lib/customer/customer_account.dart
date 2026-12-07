import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../services/auth_service.dart';
import '../login_page.dart';
import '../core/theme_controller.dart';

/// Halaman akun khusus customer.
class CustomerAccount extends StatefulWidget {
  const CustomerAccount({super.key});

  @override
  State<CustomerAccount> createState() => _CustomerAccountState();
}

class _CustomerAccountState extends State<CustomerAccount> {
  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  void _editProfile() {
    final user = AppStore.currentUser;
    if (user == null) return;
    final namaC = TextEditingController(text: user.nama);
    final emailC = TextEditingController(text: user.email);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Edit Profil', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 16),
            TextFormField(controller: namaC, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
            const SizedBox(height: 12),
            TextFormField(controller: emailC, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                final nama = namaC.text.trim();
                final email = emailC.text.trim();
                if (nama.isEmpty) {
                  showError(ctx, 'Nama tidak boleh kosong');
                  return;
                }
                if (!email.contains('@')) {
                  showError(ctx, 'Email tidak valid');
                  return;
                }
                final updated = AppUser(
                  id: user.id,
                  nama: nama,
                  email: email,
                  password: user.password,
                  role: user.role,
                  identitas: user.identitas,
                  kelas: user.kelas,
                  points: user.points,
                );
                try {
                  await AppStore.updateUser(updated);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (!mounted) return;
                  setState(() {});
                  showSuccess(context, 'Profil berhasil diperbarui.');
                } catch (e) {
                  if (!ctx.mounted) return;
                  final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
                  showError(ctx, raw.isEmpty ? 'Gagal memperbarui profil.' : raw);
                }
              },
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      namaC.dispose();
      emailC.dispose();
    });
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ListTile(title: Text('Pengaturan', style: TextStyle(fontWeight: FontWeight.w800))),
          ValueListenableBuilder<bool>(
            valueListenable: ThemeController.instance,
            builder: (context, dark, _) => SwitchListTile(
              title: const Text('Mode Gelap'),
              value: dark,
              onChanged: (v) => ThemeController.instance.toggle(v),
            ),
          ),
          const SwitchListTile(title: Text('Notifikasi Push'), value: true, onChanged: null),
        ],
      ),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Bantuan'),
        content: const Text('Hubungi admin melalui chat internal atau email admin@nongkrongin.univ untuk masalah akun.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
    );
  }

  Widget _menuItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AppStore.currentUser;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Akun Saya', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        Text('Kelola profil dan preferensi akunmu.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.primary,
                  child: Text(
                    user != null && user.nama.isNotEmpty ? user.nama[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.nama ?? 'Mahasiswa', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      Text(user?.email ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppTheme.muted, fontSize: 13)),
                      if (user != null)
                        Text('${user.identitas}${user.kelas != null ? ' • ${user.kelas}' : ''}', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _menuItem(Icons.edit_rounded, 'Edit Profil', _editProfile),
              const Divider(height: 1),
              _menuItem(Icons.settings_rounded, 'Pengaturan', _showSettings),
              const Divider(height: 1),
              _menuItem(Icons.help_outline_rounded, 'Bantuan', _showHelp),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _logout,
          style: FilledButton.styleFrom(backgroundColor: AppTheme.error, minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}
