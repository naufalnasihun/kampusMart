import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Header konsisten untuk semua role (Admin, Kasir, Mahasiswa).
/// Dipakai di [Scaffold.appBar] — AppBar menangani SafeArea status bar.
class NongkronginAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String role;
  final IconData roleIcon;
  final List<Widget>? actions;
  final bool showMenuButton;
  final bool showBack;
  final VoidCallback? onMenu;

  const NongkronginAppBar({
    super.key,
    required this.title,
    required this.role,
    required this.roleIcon,
    this.actions,
    this.showMenuButton = false,
    this.showBack = false,
    this.onMenu,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      leading: showBack
          ? IconButton(
              icon: const Icon(Icons.arrow_back_rounded, size: 24),
              onPressed: () => Navigator.pop(context),
            )
          : null,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      shape: const Border(bottom: BorderSide(color: AppTheme.line, width: 0.5)),
      titleSpacing: 0,
      title: Row(
        children: [
          if (showMenuButton)
            IconButton(
              icon: const Icon(Icons.menu_rounded, size: 24),
              onPressed: onMenu ?? () => Scaffold.of(context).openDrawer(),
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
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppTheme.ink),
                ),
                Text(
                  'Nongkrongin Univ • $role',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: actions ?? [],
    );
  }
}
