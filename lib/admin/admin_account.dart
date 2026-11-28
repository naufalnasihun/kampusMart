import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../login_page.dart';
import '../services/auth_service.dart';
import '../core/theme_controller.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  void _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await AuthService().logout();
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
    }
  }

  Widget _menuItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
      onTap: onTap,
    );
  }

  void _editProfile(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Edit Profil', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 16),
            TextFormField(initialValue: AppStore.currentUser?.nama, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
            const SizedBox(height: 12),
            TextFormField(initialValue: AppStore.currentUser?.email, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Simpan Perubahan')),
          ],
        ),
      ),
    );
  }

  void _showSettings(BuildContext context) {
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
          SwitchListTile(title: const Text('Notifikasi Push'), value: true, onChanged: (v) {}),
        ],
      ),
    );
  }

  void _showHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Bantuan'),
        content: const Text('Hubungi admin melalui chat internal atau email admin@nongkrongin.univ untuk masalah akun.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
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
        Text('Kelola profil dan preferensi akun Anda.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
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
                          Text(user?.nama ?? 'User', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                          Text(user?.email ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppTheme.muted, fontSize: 13)),
                          if (user != null) Text(user.identitas, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    if (user != null) Text(roleLabel(user.role), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primary)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _menuItem(Icons.edit_rounded, 'Edit Profil', () => _editProfile(context)),
              const Divider(height: 1),
              _menuItem(Icons.settings_rounded, 'Pengaturan', () => _showSettings(context)),
              const Divider(height: 1),
              _menuItem(Icons.help_outline_rounded, 'Bantuan', () => _showHelp(context)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _logout(context),
          style: FilledButton.styleFrom(backgroundColor: AppTheme.error, minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}