import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

class AdminReports extends StatelessWidget {
  const AdminReports({super.key});

  @override
  Widget build(BuildContext context) {
    final pesanans = [...AppStore.pesanans]..sort((a, b) => b.waktu.compareTo(a.waktu));
    final total = pesanans.fold<int>(0, (a, b) => a + b.total);
    final count = pesanans.length;
    final avg = count == 0 ? 0 : total ~/ count;
    final totalItems = pesanans.fold<int>(0, (a, p) => a + p.items.fold<int>(0, (x, it) => x + it.qty));
    final topMenus = _topMenus(pesanans);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('Laporan Penjualan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20))),
        OutlinedButton.icon(
          onPressed: () => _exportCsv(context, pesanans),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Ekspor CSV'),
        ),
      ]),
      const SizedBox(height: 4),
      Text('Ringkasan penjualan dan rekap transaksi kantin.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _statCard('Total Penjualan', rupiah(total), Icons.attach_money_rounded, AppTheme.primary)),
        const SizedBox(width: 12),
        Expanded(child: _statCard('Total Transaksi', '$count', Icons.receipt_long_rounded, AppTheme.ink)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _statCard('Rata-rata / Transaksi', rupiah(avg), Icons.trending_up_rounded, AppTheme.success)),
        const SizedBox(width: 12),
        Expanded(child: _statCard('Item Terjual', '$totalItems', Icons.local_mall_rounded, AppTheme.warning)),
      ]),
      const SizedBox(height: 16),
      const Text('Menu Terlaris', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 10),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: topMenus.isEmpty
              ? Text('Belum ada penjualan.', style: TextStyle(color: AppTheme.muted, fontSize: 13))
              : Column(children: [
                  for (int i = 0; i < topMenus.length; i++) ...[
                    _menuTerlaris(i + 1, topMenus[i].key, topMenus[i].value),
                    if (i != topMenus.length - 1) const Divider(),
                  ],
                ]),
        ),
      ),
      const SizedBox(height: 16),
      const Text('Riwayat Transaksi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 10),
      if (pesanans.isEmpty)
        emptyState(icon: Icons.receipt_long_rounded, title: 'Belum ada transaksi', subtitle: 'Transaksi akan muncul di sini setelah ada pesanan.')
      else
        Card(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(children: [
              for (int i = 0; i < pesanans.length; i++) ...[
                _transaksiRow(pesanans[i]),
                if (i != pesanans.length - 1) const Divider(height: 18),
              ],
            ]),
          ),
        ),
    ]);
  }

  /// Agregasi jumlah item terjual per menu, diurutkan dari terlaris.
  List<MapEntry<String, int>> _topMenus(List<Pesanan> list) {
    final map = <String, int>{};
    for (final p in list) {
      for (final it in p.items) {
        map[it.nama] = (map[it.nama] ?? 0) + it.qty;
      }
    }
    final entries = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(5).toList();
  }

  String _fmtDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  String _buildCsv(List<Pesanan> list) {
    final b = StringBuffer();
    b.writeln('Nomor,Tanggal,Customer,NIM,Status,Item,Total');
    for (final p in list) {
      final items = p.items.map((e) => '${e.nama} x${e.qty}').join('; ');
      b.writeln([
        p.nomor,
        _fmtDate(p.waktu),
        p.customerNama,
        p.nim,
        statusLabel(p.status),
        '"$items"',
        p.total.toString(),
      ].join(','));
    }
    b.writeln();
    b.writeln('Total Penjualan,${list.fold<int>(0, (a, p) => a + p.total)}');
    b.writeln('Jumlah Transaksi,${list.length}');
    return b.toString();
  }

  void _exportCsv(BuildContext context, List<Pesanan> list) {
    if (list.isEmpty) {
      showError(context, 'Belum ada transaksi untuk diekspor.');
      return;
    }
    final csv = _buildCsv(list);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Pratinjau CSV', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 4),
          Text('Salin data lalu tempel ke Excel / Google Sheets.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(maxHeight: 280),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
            child: SingleChildScrollView(child: SelectableText(csv, style: const TextStyle(fontSize: 11.5))),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csv));
              Navigator.pop(ctx);
              showSuccess(context, 'Laporan disalin ke clipboard.');
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Salin ke Clipboard'),
          ),
        ]),
      ),
    );
  }

  Widget _statCard(String title, String val, IconData icon, Color color) {
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(height: 8),
      Text(val, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      Text(title, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
    ])));
  }

  Widget _menuTerlaris(int rank, String nama, int terjual) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
      Container(
        width: 24, height: 24, alignment: Alignment.center,
        decoration: BoxDecoration(color: rank <= 3 ? AppTheme.primarySoft : AppTheme.bg, borderRadius: BorderRadius.circular(8)),
        child: Text('$rank', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: rank <= 3 ? AppTheme.primary : AppTheme.muted)),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
      Text('$terjual terjual', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800)),
    ]));
  }

  Widget _transaksiRow(Pesanan p) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10), child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(p.nomor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(width: 8),
          badgeStatus(statusLabel(p.status)),
        ]),
        const SizedBox(height: 2),
        Text('${p.customerNama} • ${_fmtDate(p.waktu)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
      ])),
      Text(rupiah(p.total), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.primary)),
    ]));
  }
}
