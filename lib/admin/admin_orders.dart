import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../features/orders/order_detail_page.dart';

class AdminOrders extends StatefulWidget {
  const AdminOrders({super.key});
  @override
  State<AdminOrders> createState() => _AdminOrdersState();
}

class _AdminOrdersState extends State<AdminOrders> {
  OrderStatus? _filter;

  List<Pesanan> get _filtered {
    return AppStore.pesanans.where((p) {
      if (_filter != null && p.status != _filter) return false;
      return true;
    }).toList()..sort((a, b) => b.waktu.compareTo(a.waktu));
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Pesanan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        const Text('Kelola semua pesanan dari semua customer.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(null, 'Semua'),
              ...OrderStatus.values.map((s) => _chip(s, statusLabel(s))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          emptyState(icon: Icons.receipt_long_rounded, title: 'Tidak ada pesanan', subtitle: 'Belum ada transaksi hari ini.')
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  for (int i = 0; i < list.length; i++) ...[
                    _orderTile(list[i]),
                    if (i != list.length - 1) const Divider(height: 20),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _chip(OrderStatus? s, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(label: Text(label), selected: _filter == s, onSelected: (_) => setState(() => _filter = s)),
    );
  }

  Widget _orderTile(Pesanan p) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailPage(pesanan: p))),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.receipt_rounded, color: AppTheme.primary, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(p.nomor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      const SizedBox(width: 8),
                      badgeStatus(statusLabel(p.status)),
                    ],
                  ),
                  Text('${p.customerNama} • ${p.nim} • ${p.username}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                  Text(p.items.map((e) => '${e.nama} x${e.qty}').join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                  Text(rupiah(p.total), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}
