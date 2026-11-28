import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';

class AdminBantuan extends StatelessWidget {
  const AdminBantuan({super.key});

  static const List<(IconData, String, String)> _faq = [
    (
      Icons.restaurant_menu_rounded,
      'Bagaimana cara mengelola menu?',
      'Buka menu "Kelola Menu" dari panel samping. Di sana Anda dapat menambah menu baru, mengubah harga, mengubah ketersediaan, serta menghapus menu yang tidak dijual lagi.',
    ),
    (
      Icons.receipt_long_rounded,
      'Bagaimana cara mengubah status pesanan?',
      'Buka halaman "Pesanan", pilih pesanan yang ingin diproses, lalu ubah statusnya (Menunggu → Diproses → Siap Diambil → Selesai) agar pembeli mendapat informasi terbaru.',
    ),
    (
      Icons.people_rounded,
      'Bagaimana cara mengelola pengguna?',
      'Gunakan halaman "Pengguna" untuk melihat daftar akun, menambah pengguna baru, mengubah data, atau menghapus akun. Pastikan peran (Admin, Kasir, Customer) sudah sesuai.',
    ),
    (
      Icons.chat_bubble_rounded,
      'Bagaimana cara membalas chat pembeli?',
      'Buka halaman "Chat", cari pesanan terkait, lalu tekan tombol "Balas". Percakapan berlangsung antara pembeli dan kasir untuk menanyakan ketersediaan atau catatan pesanan.',
    ),
    (
      Icons.analytics_rounded,
      'Di mana saya bisa melihat laporan penjualan?',
      'Buka halaman "Laporan" untuk ringkasan penjualan dan "Analitik" untuk statistik lengkap seperti total pendapatan, distribusi status pesanan, dan menu terlaris.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Bantuan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        const Text(
          'Pertanyaan yang sering diajukan seputar penggunaan aplikasi.',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              for (int i = 0; i < _faq.length; i++) ...[
                _faqTile(_faq[i]),
                if (i != _faq.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kontak & Dukungan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.ink)),
                const SizedBox(height: 12),
                const _ContactRow(icon: Icons.email_rounded, label: 'Email Admin', value: 'admin@unhasy.ac.id'),
                const SizedBox(height: 12),
                const _ContactRow(icon: Icons.schedule_rounded, label: 'Jam Operasional', value: 'Senin – Jumat, 08:00 – 17:00 WIB'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _faqTile((IconData, String, String) item) {
    return ExpansionTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)),
        child: Icon(item.$1, color: AppTheme.primary, size: 18),
      ),
      title: Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppTheme.ink)),
      childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.$3, style: const TextStyle(fontSize: 13, color: AppTheme.muted, height: 1.5)),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: AppTheme.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink)),
            ],
          ),
        ),
      ],
    );
  }
}
