import 'package:flutter/material.dart';
import 'app_theme.dart';
import '../services/auth_service.dart';
import '../login_page.dart';

/// Reusable shell scaffold untuk semua role.
/// Menyediakan AppHeader konsisten, Drawer (mobile), NavigationRail (desktop),
/// dan BottomNavigationBar (mobile).
class RoleScaffold extends StatefulWidget {
  final String roleLabel;
  final IconData roleIcon;
  final List<String> titles;
  final List<IconData> icons;
  final List<Widget> pages;
  final List<Widget> Function(BuildContext context, int nav, int unreadAll)? headerActions;
  final int initialIndex;
  final int? unreadIndex; // index nav yang ada badge unread

  /// Notifier opsional untuk mengubah tab aktif dari luar (mis. dari snackbar).
  final ValueNotifier<int>? tabIndex;

  final bool showBottomNav;
  final Color? bottomNavColor;
  final Color? bottomNavSelectedColor;
  final Color? bottomNavUnselectedColor;

  const RoleScaffold({
    super.key,
    required this.roleLabel,
    required this.roleIcon,
    required this.titles,
    required this.icons,
    required this.pages,
    this.headerActions,
    this.initialIndex = 0,
    this.unreadIndex,
    this.showBottomNav = true,
    this.bottomNavColor,
    this.bottomNavSelectedColor,
    this.bottomNavUnselectedColor,
    this.tabIndex,
  });

  @override
  State<RoleScaffold> createState() => _RoleScaffoldState();
}

class _RoleScaffoldState extends State<RoleScaffold> {
  late int nav = widget.initialIndex;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    widget.tabIndex?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    final idx = widget.tabIndex?.value;
    if (idx != null && idx != nav && mounted) setState(() => nav = idx);
  }

  /// Pindah ke tab [i] (dipakai oleh rail/drawer/bottom nav) dan sinkronkan notifier.
  void _goTo(int i) {
    if (!mounted) return;
    setState(() => nav = i);
    if (widget.tabIndex != null && widget.tabIndex!.value != i) {
      widget.tabIndex!.value = i;
    }
  }

  @override
  void dispose() {
    widget.tabIndex?.removeListener(_onTabChanged);
    super.dispose();
  }

  int get unreadAll {
    // placeholder — shell bisa override melalui headerActions
    return 0;
  }

  Future<void> logout() async {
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
    if (ok != true || !mounted) return;
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;
    final titles = widget.titles;
    final icons = widget.icons;

    Widget content = widget.pages[nav];

    final rail = NavigationRail(
      selectedIndex: nav,
      onDestinationSelected: _goTo,
      extended: true,
      backgroundColor: AppTheme.surface,
      destinations: List.generate(titles.length, (i) => NavigationRailDestination(
        icon: Icon(icons[i]),
        label: Text(titles[i]),
      )),
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: _AppHeader(
          title: titles[nav],
          role: widget.roleLabel,
          roleIcon: widget.roleIcon,
          actions: widget.headerActions?.call(context, nav, 0) ?? [],
          showMenuButton: true,
          onMenu: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      drawer: isWide
          ? null
          : Drawer(
              child: ListView(padding: EdgeInsets.zero, children: [
                DrawerHeader(
                  decoration: const BoxDecoration(color: AppTheme.primary),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                        child: Icon(widget.roleIcon, color: AppTheme.primary),
                      ),
                      const SizedBox(height: 10),
                      Text(widget.roleLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                      Text('Nongkrongin Univ', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12)),
                    ],
                  ),
                ),
                for (int i = 0; i < titles.length; i++)
                  ListTile(
                    selected: nav == i,
                    leading: Icon(icons[i]),
                    title: Text(titles[i]),
                    onTap: () { _goTo(i); Navigator.pop(context); },
                  ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Keluar'),
                  onTap: logout,
                ),
              ]),
            ),
      body: Row(
        children: [
          if (isWide)
            Container(
              decoration: BoxDecoration(color: AppTheme.surface, border: Border(right: BorderSide(color: AppTheme.line))),
              child: Column(children: [
                Expanded(child: rail),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: OutlinedButton.icon(
                    onPressed: logout,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Keluar'),
                  ),
                ),
              ]),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: content,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide || !widget.showBottomNav
          ? null
          : BottomNavigationBar(
              backgroundColor: widget.bottomNavColor ?? AppTheme.surface,
              selectedItemColor: widget.bottomNavSelectedColor ?? AppTheme.primary,
              unselectedItemColor: widget.bottomNavUnselectedColor ?? AppTheme.muted,
              type: BottomNavigationBarType.fixed,
              currentIndex: nav,
              onTap: _goTo,
              items: List.generate(titles.length, (i) => BottomNavigationBarItem(
                icon: Icon(icons[i]),
                label: titles[i],
              )),
            ),
    );
  }
}

class _AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String role;
  final IconData roleIcon;
  final List<Widget> actions;
  final bool showMenuButton;
  final VoidCallback? onMenu;

  const _AppHeader({
    required this.title,
    required this.role,
    required this.roleIcon,
    this.actions = const [],
    this.showMenuButton = true,
    this.onMenu,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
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
            if (showMenuButton)
              IconButton(
                icon: const Icon(Icons.menu, size: 24),
                onPressed: onMenu ?? () => Scaffold.of(context).openDrawer(),
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(roleIcon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                  Text(
                    'Nongkrongin Univ • $role',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
