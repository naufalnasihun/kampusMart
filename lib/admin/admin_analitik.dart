import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

class AdminAnalitik extends StatelessWidget {
  const AdminAnalitik({super.key});

  @override
  Widget build(BuildContext context) {
    final pesanans = AppStore.pesanans;
    final totalPendapatan = pesanans.fold(0, (a, b) => a + b.total);
    final jumlahSelesai = pesanans.where((p) => p.status == OrderStatus.selesai).length;
    final totalPesanan = pesanans.length;
    final rataRata = totalPesanan == 0 ? 0.0 : (totalPendapatan / totalPesanan);

    final statusCounts = <OrderStatus, int>{for (final s in OrderStatus.values) s: 0};
    for (final p in pesanans) {
      statusCounts[p.status] = (statusCounts[p.status] ?? 0) + 1;
    }

    final qtyByMenu = <String, int>{};
    for (final p in pesanans) {
      for (final it in p.items) {
        qtyByMenu[it.nama] = (qtyByMenu[it.nama] ?? 0) + it.qty;
      }
    }
    final topMenu = qtyByMenu.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5 = topMenu.take(5).toList();
    final maxQty = top5.isEmpty ? 0 : top5.first.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Analitik', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        const Text(
          'Ringkasan performa penjualan kantin berdasarkan data pesanan.',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _statCard('Total Pesanan', '$totalPesanan', Icons.receipt_long_rounded, AppTheme.primary),
            _statCard('Total Pendapatan', rupiah(totalPendapatan), Icons.payments_rounded, AppTheme.success),
            _statCard('Pesanan Selesai', '$jumlahSelesai', Icons.task_alt_rounded, AppTheme.primaryDark),
            _statCard('Rata-rata Pesanan', rupiah(rataRata.round()), Icons.trending_up_rounded, AppTheme.warning),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Distribusi Status Pesanan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final s in OrderStatus.values)
                  _statusBar(s, statusCounts[s] ?? 0, totalPesanan),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('Top 5 Menu Terlaris', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: top5.isEmpty
                ? const Text('Belum ada data penjualan menu.', style: TextStyle(color: AppTheme.muted, fontSize: 13))
                : Column(
                    children: [
                      for (int i = 0; i < top5.length; i++) ...[
                        _topMenuRow(i + 1, top5[i].key, top5[i].value, maxQty),
                        if (i != top5.length - 1) const SizedBox(height: 12),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return SizedBox(
      width: 230,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 10),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.ink)),
              const SizedBox(height: 2),
              Text(title, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBar(OrderStatus status, int count, int total) {
    final fraction = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(statusLabel(status), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.ink))),
              Text('$count pesanan', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.primary)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: AppTheme.primarySoft,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topMenuRow(int rank, String nama, int qty, int maxQty) {
    final fraction = maxQty == 0 ? 0.0 : qty / maxQty;
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(8)),
          child: Text('$rank', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.primary)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.ink))),
                  const SizedBox(width: 8),
                  Text('$qty terjual', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.primary)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 6,
                  backgroundColor: AppTheme.bg,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.success),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
