import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../app_store.dart';
import '../login_page.dart';
import '../services/auth_service.dart';
import 'admin_account.dart';
import 'admin_dashboard.dart';
import 'admin_orders.dart';
import 'admin_menus.dart';
import 'admin_users.dart';
import 'admin_inventory.dart';
import 'admin_reports.dart';

// New admin pages
import 'admin_chat.dart';
import 'admin_role_permission.dart';
import 'admin_analitik.dart';
import 'admin_notifikasi.dart';
import 'admin_aktivitas_sistem.dart';
import 'admin_pengaturan.dart';
import 'admin_bantuan.dart';
import 'admin_voucher.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _idx = 0; // 0 Dashboard, 1 Pesanan, 2 Menu, 3 Pengguna, 4 Akun
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Main navigation titles
  final List<String> _titles = ['Dashboard', 'Pesanan', 'Menu', 'Pengguna', 'Akun'];

  int get _unreadNotif {
    final me = AppStore.currentUser;
    return me == null ? 0 : AppStore.unreadNotifications(me.id);
  }

  void _openNotifications() {
    final me = AppStore.currentUser;
    if (me == null) return;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => const AdminNotifikasiSheet(),
    ).then((_) {
      AppStore.markNotificationsRead(me.id);
      if (mounted) setState(() {});
    });
  }

  void _openDrawerPage(Widget page, String title) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: page,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppTheme.primary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.primary),
                ),
                const SizedBox(height: 10),
                Text(
                  AppStore.currentUser?.nama ?? 'Admin',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                Text(
                  AppStore.currentUser?.email ?? '',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // UTAMA
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'UTAMA',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.muted,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_rounded, color: AppTheme.primary),
            title: const Text('Dashboard'),
            selected: _idx == 0,
            onTap: () {
              setState(() => _idx = 0);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_rounded, color: AppTheme.primary),
            title: const Text('Pesanan'),
            selected: _idx == 1,
            onTap: () {
              setState(() => _idx = 1);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.chat_bubble_rounded, color: AppTheme.primary),
            title: const Text('Chat'),
            onTap: () => _openDrawerPage(const AdminChat(), 'Chat'),
          ),

          const Divider(),

          // PENGELOLAAN
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'PENGELOLAAN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.muted,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.restaurant_menu_rounded, color: AppTheme.primary),
            title: const Text('Kelola Menu'),
            onTap: () => _openDrawerPage(const AdminMenus(), 'Kelola Menu'),
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2_rounded, color: AppTheme.primary),
            title: const Text('Stok / Inventori'),
            onTap: () => _openDrawerPage(const AdminInventory(), 'Inventori'),
          ),
          ListTile(
            leading: const Icon(Icons.people_rounded, color: AppTheme.primary),
            title: const Text('Pengguna'),
            onTap: () => _openDrawerPage(const AdminUsers(), 'Pengguna'),
          ),
          ListTile(
            leading: const Icon(Icons.local_offer_rounded, color: AppTheme.primary),
            title: const Text('Voucher & Diskon'),
            onTap: () => _openDrawerPage(const AdminVoucher(), 'Voucher & Diskon'),
          ),
          ListTile(
            leading: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.primary),
            title: const Text('Role & Permission'),
            onTap: () => _openDrawerPage(const AdminRolePermission(), 'Role & Permission'),
          ),

          const Divider(),

          // LAPORAN
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'LAPORAN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.muted,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.analytics_rounded, color: AppTheme.primary),
            title: const Text('Laporan'),
            onTap: () => _openDrawerPage(const AdminReports(), 'Laporan'),
          ),
          ListTile(
            leading: const Icon(Icons.bar_chart_rounded, color: AppTheme.primary),
            title: const Text('Analitik'),
            onTap: () => _openDrawerPage(const AdminAnalitik(), 'Analitik'),
          ),

          const Divider(),

          // SISTEM
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'SISTEM',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.muted,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_none_rounded, color: AppTheme.primary),
            title: const Text('Notifikasi'),
            onTap: () => _openDrawerPage(const AdminNotifikasi(), 'Notifikasi'),
          ),
          ListTile(
            leading: const Icon(Icons.event_note_rounded, color: AppTheme.primary),
            title: const Text('Aktivitas Sistem'),
            onTap: () => _openDrawerPage(const AdminAktivitasSistem(), 'Aktivitas Sistem'),
          ),
          ListTile(
            leading: const Icon(Icons.settings_rounded, color: AppTheme.primary),
            title: const Text('Pengaturan'),
            onTap: () => _openDrawerPage(const AdminPengaturan(), 'Pengaturan'),
          ),

          const Divider(),

          // BANTUAN
          ListTile(
            leading: const Icon(Icons.help_outline_rounded, color: AppTheme.primary),
            title: const Text('Bantuan'),
            onTap: () => _openDrawerPage(const AdminBantuan(), 'Bantuan'),
          ),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppTheme.error),
            title: const Text('Keluar'),
            onTap: () {
              Navigator.pop(context);
              _showLogoutDialog();
            },
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok == true && mounted) {
      await AuthService().logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
            (_) => false,
      );
    }
  }

  Widget _buildHeader() {
    return SafeArea(
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border(bottom: BorderSide(color: AppTheme.line, width: 0.5)),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.menu, size: 24),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titles[_idx],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                  Text(
                    'Nongkrongin Univ • Admin',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: _openNotifications,
              tooltip: 'Notifikasi',
              icon: Badge(
                label: Text('$_unreadNotif'),
                isLabelVisible: _unreadNotif > 0,
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
            IconButton(
              onPressed: () => _openDrawerPage(const AdminChat(), 'Chat'),
              icon: const Icon(Icons.chat_bubble_rounded),
            ),
            IconButton(
              onPressed: _showLogoutDialog,
              icon: const Icon(Icons.logout_rounded),
              color: AppTheme.error,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;
    // Build content based on _idx
    Widget content;
    switch (_idx) {
      case 1:
        content = const AdminOrders();
        break;
      case 2:
        content = const AdminMenus();
        break;
      case 3:
        content = const AdminUsers();
        break;
      case 4:
        content = const AccountPage();
        break;
      default:
        content = const AdminDashboard();
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: _buildHeader(),
      ),
      drawer: _buildDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: content,
          ),
        ),
      ),
      bottomNavigationBar: isWide
          ? null
          : BottomNavigationBar(
              backgroundColor: AppTheme.surface,
              selectedItemColor: AppTheme.primary,
              unselectedItemColor: AppTheme.muted,
              type: BottomNavigationBarType.fixed,
              currentIndex: _idx,
              onTap: (i) => setState(() => _idx = i),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Dashboard'),
                BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'Pesanan'),
                BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu_rounded), label: 'Menu'),
                BottomNavigationBarItem(icon: Icon(Icons.people_rounded), label: 'Pengguna'),
                BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Akun'),
              ],
            ),
    );
  }
}