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
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Segarkan tampilan saat socket menerima pesanan baru / status berubah.
    AppStore.orderVersion.addListener(_onOrdersChanged);
  }

  void _onOrdersChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppStore.orderVersion.removeListener(_onOrdersChanged);
    _search.dispose();
    super.dispose();
  }

  List<Pesanan> get _filtered {
    final q = _query.trim().toLowerCase();
    return AppStore.pesanans.where((p) {
      if (_filter != null && p.status != _filter) return false;
      if (q.isEmpty) return true;
      return p.nomor.toLowerCase().contains(q) ||
          p.customerNama.toLowerCase().contains(q) ||
          p.nim.toLowerCase().contains(q) ||
          p.username.toLowerCase().contains(q) ||
          p.items.any((it) => it.nama.toLowerCase().contains(q));
    }).toList()..sort((a, b) => b.waktu.compareTo(a.waktu));
  }

  Future<void> _refresh() async {
    await AppStore.syncFromApi();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Pesanan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
            const SizedBox(height: 4),
            Text('Kelola semua pesanan dari semua customer.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari nomor, nama, NIM, atau menu…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Bersihkan',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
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
              emptyState(
                icon: Icons.search_off_rounded,
                title: 'Tidak ada pesanan',
                subtitle: _query.isEmpty ? 'Belum ada transaksi hari ini.' : 'Tidak ada pesanan yang cocok dengan "$_query".',
              )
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
            const SizedBox(height: 16),
          ],
        ),
      ),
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
                  Text('${p.customerNama} • ${p.nim} • ${p.username}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                  Text(p.items.map((e) => '${e.nama} x${e.qty}').join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                  Text(rupiah(p.total), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}
