import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../core/theme_controller.dart';

class AdminPengaturan extends StatefulWidget {
  const AdminPengaturan({super.key});

  @override
  State<AdminPengaturan> createState() => _AdminPengaturanState();
}

class _AdminPengaturanState extends State<AdminPengaturan> {
  final _namaKantin = TextEditingController(text: 'Nongkrongin Univ');
  final _jamBuka = TextEditingController(text: '08:00');
  final _jamTutup = TextEditingController(text: '21:00');
  final _alamat = TextEditingController(text: 'Jl. Adisucipto No. 1, Kampus UNHASY');
  final _deskripsi = TextEditingController(
    text: 'Kantin kampus yang menyediakan makanan dan minuman segar untuk mahasiswa.',
  );

  bool _terimaOnline = true;
  bool _tampilMenuHabis = false;

  @override
  void dispose() {
    _namaKantin.dispose();
    _jamBuka.dispose();
    _jamTutup.dispose();
    _alamat.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Pengaturan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          'Konfigurasi informasi dan operasional kantin.',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Informasi Kantin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.ink)),
                const SizedBox(height: 14),
                _field('Nama Kantin', _namaKantin, Icons.storefront_rounded),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _field('Jam Buka', _jamBuka, Icons.access_time_rounded)),
                    const SizedBox(width: 12),
                    Expanded(child: _field('Jam Tutup', _jamTutup, Icons.access_time_filled_rounded)),
                  ],
                ),
                const SizedBox(height: 12),
                _field('Alamat', _alamat, Icons.location_on_rounded),
                const SizedBox(height: 12),
                _field('Deskripsi', _deskripsi, Icons.description_rounded, maxLines: 3),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  value: _terimaOnline,
                  onChanged: (v) => setState(() => _terimaOnline = v),
                  title: const Text('Terima Pesanan Online', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text('Izinkan pembeli membuat pesanan melalui aplikasi.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _tampilMenuHabis,
                  onChanged: (v) => setState(() => _tampilMenuHabis = v),
                  title: const Text('Tampilkan Menu Habis', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text('Tampilkan menu yang stoknya habis pada daftar pembeli.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ),
                const Divider(height: 1),
                ValueListenableBuilder<bool>(
                  valueListenable: ThemeController.instance,
                  builder: (context, dark, _) => SwitchListTile(
                    value: dark,
                    onChanged: (v) => ThemeController.instance.toggle(v),
                    title: const Text('Mode Gelap', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text('Aktifkan tampilan gelap pada seluruh aplikasi.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () => showSuccess(context, 'Pengaturan disimpan.'),
            icon: const Icon(Icons.save_rounded, size: 18),
            label: const Text('Simpan Pengaturan'),
          ),
        ),
      ],
    );
  }

  Widget _field(String label, TextEditingController controller, IconData icon, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}
