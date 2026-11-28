import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../app_store.dart';

class AdminInventory extends StatefulWidget {
  const AdminInventory({super.key});
  @override
  State<AdminInventory> createState() => _AdminInventoryState();
}

class _AdminInventoryState extends State<AdminInventory> {
  @override
  Widget build(BuildContext context) {
    final list = AppStore.menus;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Inventori Stok', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
      const SizedBox(height: 12),
      ...list.map((m) {
        final status = m.stok == 0 ? 'Habis' : (m.stok < 3 ? 'Menipis' : 'Aman');
        final color = m.stok == 0 ? AppTheme.error : (m.stok < 3 ? const Color(0xFFF59E0B) : AppTheme.success);
        return Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
          leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)), child: Icon(Icons.inventory_2_rounded, color: AppTheme.primary, size: 20)),
          title: Text(m.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('Stok: ${m.stok}'),
          trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(999)), child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color))),
        ));
      }),
    ]);
  }
}
