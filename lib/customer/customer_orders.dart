import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../features/orders/order_detail_page.dart';
import '../features/receipt/receipt_page.dart';
import '../features/chat/chat_sheet.dart';
import '../features/orders/order_qr_dialog.dart';

/// Riwayat pesanan milik customer yang sedang login.
class CustomerOrders extends StatefulWidget {
  const CustomerOrders({super.key});

  @override
  State<CustomerOrders> createState() => _CustomerOrdersState();
}

class _CustomerOrdersState extends State<CustomerOrders> {
  OrderStatus? _filter;

  List<Pesanan> get _orders {
    final user = AppStore.currentUser;
    if (user == null) return [];
    var list = AppStore.pesanans.where((p) => p.userId == user.id).toList()
      ..sort((a, b) => b.waktu.compareTo(a.waktu));
    if (_filter != null) list = list.where((p) => p.status == _filter).toList();
    return list;
  }

  String _fmt(DateTime d) =>
      '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final orders = _orders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Riwayat Pesanan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        Text('Semua pesanan yang pernah kamu buat di kantin.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(label: const Text('Semua'), selected: _filter == null, onSelected: (_) => setState(() => _filter = null)),
            for (final s in OrderStatus.values)
              ChoiceChip(label: Text(statusLabel(s)), selected: _filter == s, onSelected: (_) => setState(() => _filter = s)),
          ],
        ),
        const SizedBox(height: 12),
        if (orders.isEmpty)
          emptyState(
            icon: Icons.receipt_long_rounded,
            title: 'Belum ada pesanan',
            subtitle: 'Yuk pesan menu favoritmu di kantin, riwayat akan tampil di sini.',
          )
        else
          for (final p in orders) _orderCard(p),
      ],
    );
  }

  Widget _orderCard(Pesanan p) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(p.nomor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                          badgeStatus(statusLabel(p.status)),
                        ],
                      ),
                      Text(_fmt(p.waktu), style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                    ],
                  ),
                ),
                Text(rupiah(p.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppTheme.primary)),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
              child: Column(
                children: [
                  for (final it in p.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(it.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                          Text('x${it.qty}', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                          const SizedBox(width: 10),
                          Text(rupiah(it.subtotal), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailPage(pesanan: p))),
                  icon: const Icon(Icons.visibility_rounded, size: 16),
                  label: const Text('Detail', style: TextStyle(fontSize: 12)),
                ),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReceiptPage(pesanan: p))),
                  icon: const Icon(Icons.print_rounded, size: 16),
                  label: const Text('Struk', style: TextStyle(fontSize: 12)),
                ),
                OutlinedButton.icon(
                  onPressed: () => openChat(context, pesananId: p.id, nomor: p.nomor).then((_) => setState(() {})),
                  icon: Badge(
                    label: Text('${AppStore.unreadFor(p.id, AppStore.currentUser?.id ?? '')}'),
                    isLabelVisible: AppStore.unreadFor(p.id, AppStore.currentUser?.id ?? '') > 0,
                    child: const Icon(Icons.chat_bubble_rounded, size: 16),
                  ),
                  label: const Text('Chat', style: TextStyle(fontSize: 12)),
                ),
                if (p.status != OrderStatus.selesai)
                  FilledButton.icon(
                    onPressed: () => showOrderQr(context, nomor: p.nomor, customerNama: p.customerNama, nim: p.nim),
                    icon: const Icon(Icons.qr_code_rounded, size: 16),
                    label: const Text('QR', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
