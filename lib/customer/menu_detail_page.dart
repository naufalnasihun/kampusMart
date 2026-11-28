import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

class MenuDetailPage extends StatefulWidget {
  final MenuItem menu;
  const MenuDetailPage({super.key, required this.menu});

  @override
  State<MenuDetailPage> createState() => _MenuDetailPageState();
}

class _MenuDetailPageState extends State<MenuDetailPage> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final m = widget.menu;
    final available = m.tersedia && m.stok > 0;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: Text(m.nama)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 180,
            child: foodPlaceholder(m.kategori == 'Minuman' ? Icons.local_cafe_rounded : Icons.restaurant_rounded),
          ),
          const SizedBox(height: 16),
          Text(m.nama, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          const SizedBox(height: 4),
          Text(m.kategori, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
          const SizedBox(height: 12),
          Text(m.deskripsi, style: const TextStyle(fontSize: 13.5, height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Text(rupiah(m.harga), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w900, fontSize: 20)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: available ? AppTheme.success.withValues(alpha: 0.12) : AppTheme.error.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)), child: Text(available ? 'Tersedia' : 'Habis', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: available ? AppTheme.success : AppTheme.error))),
          ]),
          const SizedBox(height: 4),
          Text('Stok: ${m.stok}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
            Text('$_qty', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
            IconButton(onPressed: available && _qty < m.stok ? () => setState(() => _qty++) : null, icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primary)),
          ]),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: available ? () {
              for (var i = 0; i < _qty; i++) { AppStore.addToCart(m); }
              showSuccess(context, '$_qty x ${m.nama} ditambahkan ke keranjang.');
              Navigator.pop(context);
            } : null,
            icon: const Icon(Icons.shopping_cart_rounded),
            label: const Text('Tambah ke Keranjang'),
          ),
        ],
      ),
    );
  }
}
