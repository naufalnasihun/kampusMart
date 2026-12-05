import 'package:flutter/material.dart';
import '../widgets/role_scaffold.dart';
import '../widgets/app_theme.dart';
import '../app_store.dart';
import 'cart_page.dart';
import 'customer_dashboard.dart';
import 'customer_menu_page.dart';
import 'customer_orders.dart';
import 'customer_account.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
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
    if (user == null) return;
    final notifs = AppStore.notificationsFor(user.id);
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
            if (notifs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Belum ada notifikasi. Perubahan status pesananmu akan tampil di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.muted, fontSize: 13),
                ),
              )
            else
              ...notifs.take(10).map((n) {
                final waktu = DateTime.tryParse(n['waktu']?.toString() ?? '');
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.notifications_none_rounded, color: AppTheme.primary, size: 18),
                  ),
                  title: Text(
                    n['title']?.toString() ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    n['body']?.toString() ?? '',
                    style: TextStyle(fontSize: 12, color: AppTheme.muted),
                  ),
                  trailing: waktu != null
                      ? Text(
                          '${waktu.day.toString().padLeft(2, '0')}/${waktu.month.toString().padLeft(2, '0')} ${waktu.hour.toString().padLeft(2, '0')}:${waktu.minute.toString().padLeft(2, '0')}',
                          style: TextStyle(fontSize: 10, color: AppTheme.muted),
                        )
                      : null,
                );
              }),
          ],
        ),
      ),
    ).then((_) {
      // Tandai semua notifikasi user sebagai sudah dibaca setelah ditutup.
      AppStore.markNotificationsRead(user.id);
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = AppStore.cart.fold<int>(0, (s, c) => s + c.qty);
    final me = AppStore.currentUser;
    final unreadNotif = me == null ? 0 : AppStore.unreadNotifications(me.id);
    return RoleScaffold(
      roleLabel: 'Mahasiswa',
      roleIcon: Icons.person_rounded,
      tabIndex: AppStore.customerTab,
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
      headerActions: (context, nav, unread) => [
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: () => _openNotifications(context),
          icon: Badge(
            label: Text('$unreadNotif'),
            isLabelVisible: unreadNotif > 0,
            child: const Icon(Icons.notifications_none_rounded),
          ),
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
