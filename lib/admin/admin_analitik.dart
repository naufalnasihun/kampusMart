import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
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
        Text(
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
                ? Text('Belum ada data penjualan menu.', style: TextStyle(color: AppTheme.muted, fontSize: 13))
                : Column(
                    children: [
                      // Bar chart top menu
                      SizedBox(
                        height: 220,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: (maxQty * 1.2).toDouble(),
                            barTouchData: BarTouchData(
                              touchTooltipData: BarTouchTooltipData(
                                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                  final item = top5[group.x.toInt()];
                                  return BarTooltipItem('${item.key}\n${item.value} terjual', const TextStyle(color: Colors.white, fontSize: 11));
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, interval: (maxQty / 4).clamp(1, double.infinity).toDouble())),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  getTitlesWidget: (value, meta) {
                                    final idx = value.toInt();
                                    if (idx < 0 || idx >= top5.length) return const SizedBox.shrink();
                                    final name = top5[idx].key;
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(name.length > 8 ? '${name.substring(0, 8)}…' : name, style: TextStyle(fontSize: 9, color: AppTheme.muted), textAlign: TextAlign.center),
                                    );
                                  },
                                ),
                              ),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            gridData: FlGridData(show: true, drawVerticalLine: false),
                            barGroups: [
                              for (int i = 0; i < top5.length; i++)
                                BarChartGroupData(
                                  x: i,
                                  barRods: [BarChartRodData(toY: top5[i].value.toDouble(), color: AppTheme.primary, width: 22, borderRadius: BorderRadius.circular(4))],
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (int i = 0; i < top5.length; i++) ...[
                        _topMenuRow(i + 1, top5[i].key, top5[i].value, maxQty),
                        if (i != top5.length - 1) const SizedBox(height: 12),
                      ],
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 20),
        // Grafik pendapatan harian (7 hari terakhir)
        const Text('Pendapatan 7 Hari Terakhir', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: 240,
              child: _buildRevenueChart(pesanans),
            ),
          ),
        ),
      ],
    );
  }

  /// Line chart pendapatan harian selama 7 hari terakhir.
  Widget _buildRevenueChart(List<Pesanan> pesanans) {
    final now = DateTime.now();
    final days = <DateTime, int>{};
    for (int i = 6; i >= 0; i--) {
      final d = DateTime(now.year, now.month, now.day - i);
      days[d] = 0;
    }
    for (final p in pesanans) {
      final d = DateTime(p.waktu.year, p.waktu.month, p.waktu.day);
      if (days.containsKey(d)) {
        days[d] = (days[d] ?? 0) + p.total;
      }
    }
    final entries = days.entries.toList();
    final maxVal = entries.fold<int>(0, (m, e) => e.value > m ? e.value : m).toDouble();
    final spots = [
      for (int i = 0; i < entries.length; i++) FlSpot(i.toDouble(), entries[i].value.toDouble()),
    ];
    final constHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    if (maxVal == 0) {
      return Center(child: Text('Belum ada pendapatan dalam 7 hari terakhir.', style: TextStyle(color: AppTheme.muted, fontSize: 13)));
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 56,
              getTitlesWidget: (value, meta) {
                if (value == 0) return const Text('0', style: TextStyle(fontSize: 9));
                final v = (value / 1000).round();
                return Text('${v}k', style: TextStyle(fontSize: 9, color: AppTheme.muted));
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                final d = entries[idx].key;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(constHari[d.weekday - 1], style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppTheme.success,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: true, getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(radius: 4, color: AppTheme.success, strokeWidth: 2, strokeColor: Colors.white)),
            belowBarData: BarAreaData(show: true, color: AppTheme.success.withValues(alpha: 0.1)),
          ),
        ],
      ),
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
              Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.ink)),
              const SizedBox(height: 2),
              Text(title, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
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
              Expanded(child: Text(statusLabel(status), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.ink))),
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
                  Expanded(child: Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.ink))),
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
