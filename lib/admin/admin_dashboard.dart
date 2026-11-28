import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../features/orders/order_detail_page.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final users = AppStore.users.length;
    final menus = AppStore.menus.length;
    final orders = AppStore.pesanans.length;
    final waiting = AppStore.pesanans.where((e) => e.status == OrderStatus.menunggu).length;

    final recent = [...AppStore.pesanans]..sort((a, b) => b.waktu.compareTo(a.waktu));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Halo, ${AppStore.currentUser?.nama ?? 'Admin'}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        const Text('Pantau penjualan, pesanan, menu, dan pengguna kantin.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.7,
          children: [
            _statCard('Pesanan', '$orders', Icons.receipt_long_rounded, AppTheme.primary),
            _statCard('Menunggu', '$waiting', Icons.hourglass_top_rounded, const Color(0xFFF59E0B)),
            _statCard('Menu', '$menus', Icons.restaurant_menu_rounded, AppTheme.success),
            _statCard('Pengguna', '$users', Icons.people_rounded, AppTheme.ink),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Pesanan Terbaru', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 10),
        if (recent.isEmpty)
          emptyState(icon: Icons.receipt_long_rounded, title: 'Belum ada pesanan', subtitle: 'Pesanan customer akan muncul di sini.')
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  for (int i = 0; i < recent.take(5).length; i++) ...[
                    _orderCard(recent[i], context),
                    if (i < recent.take(5).length - 1) const Divider(height: 20),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _statCard(String title, String val, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(val, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.ink)),
                Text(title, style: const TextStyle(color: AppTheme.muted, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderCard(Pesanan p, BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailPage(pesanan: p))),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(10),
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
                  Text('${p.customerNama} • ${p.nim}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                  Text('${p.items.length} item • ${rupiah(p.total)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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
