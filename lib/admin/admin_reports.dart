import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';

class AdminReports extends StatelessWidget {
  const AdminReports({super.key});

  @override
  Widget build(BuildContext context) {
    final total = AppStore.pesanans.fold(0, (a, b) => a + b.total);
    final count = AppStore.pesanans.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Laporan Penjualan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _statCard('Total Penjualan', rupiah(total), Icons.attach_money_rounded, AppTheme.primary)),
        const SizedBox(width: 12),
        Expanded(child: _statCard('Total Transaksi', '$count', Icons.receipt_long_rounded, AppTheme.ink)),
      ]),
      const SizedBox(height: 16),
      const Text('Menu Terlaris', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 10),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        _menuTerlaris('Ayam Geprek', 45),
        const Divider(),
        _menuTerlaris('Nasi Goreng', 38),
        const Divider(),
        _menuTerlaris('Kopi Susu', 29),
      ]))),
    ]);
  }

  Widget _statCard(String title, String val, IconData icon, Color color) {
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(height: 8),
      Text(val, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      Text(title, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
    ])));
  }

  Widget _menuTerlaris(String nama, int terjual) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
      Text(nama, style: const TextStyle(fontWeight: FontWeight.w600)),
      const Spacer(),
      Text('$terjual terjual', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800)),
    ]));
  }
}
