import 'package:flutter/material.dart';
import '../widgets/role_scaffold.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import 'cart_page.dart';
import 'customer_dashboard.dart';
import 'customer_menu_page.dart';
import 'customer_orders.dart';
import 'customer_account.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key});

  void _openCart(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Keranjang')),
          body: const SingleChildScrollView(padding: EdgeInsets.all(16), child: CartPage()),
        ),
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    final user = AppStore.currentUser;
    final orders = user == null
        ? <Pesanan>[]
        : (AppStore.pesanans.where((p) => p.userId == user.id).toList()..sort((a, b) => b.waktu.compareTo(a.waktu)));
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Notifikasi', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text('Belum ada notifikasi. Pesananmu akan tampil di sini.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 13)),
              )
            else
              for (final p in orders.take(6))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_none_rounded, color: AppTheme.primary),
                  title: Text('${p.nomor} • ${statusLabel(p.status)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text('${p.items.length} item • ${rupiah(p.total)}'),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = AppStore.cart.fold<int>(0, (s, c) => s + c.qty);
    return RoleScaffold(
      roleLabel: 'Mahasiswa',
      roleIcon: Icons.person_rounded,
      titles: const ['Beranda', 'Menu', 'Pesanan', 'Keranjang', 'Akun'],
      icons: const [Icons.home_rounded, Icons.restaurant_menu_rounded, Icons.receipt_long_rounded, Icons.shopping_cart_rounded, Icons.person_rounded],
      pages: const [
        CustomerDashboard(),
        CustomerMenuPage(),
        CustomerOrders(),
        CartPage(),
        CustomerAccount(),
      ],
      showBottomNav: true,
      bottomNavColor: Colors.red,
      bottomNavSelectedColor: Colors.white,
      bottomNavUnselectedColor: Colors.red[200],
      headerActions: (context, nav, unread) => [
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: () => _openNotifications(context),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
        if (nav != 3)
          IconButton(
            tooltip: 'Keranjang',
            onPressed: () => _openCart(context),
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
      ],
    );
  }
}
