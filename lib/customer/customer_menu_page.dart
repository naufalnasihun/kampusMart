import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import 'menu_detail_page.dart';

/// Widget gambar menu yang mendukung URL jaringan & base64 data URL.
Widget menuImage(MenuItem m, {double? height}) {
  final foto = m.fotoUrl;
  final isData = foto != null && foto.startsWith('data:');
  if (foto == null || foto.isEmpty) {
    return foodPlaceholder(m.kategori == 'Minuman' ? Icons.local_cafe_rounded : Icons.restaurant_rounded);
  }
  if (isData) {
    return Image.memory(base64Decode(foto.split(',')[1]), fit: BoxFit.cover, errorBuilder: (_, _, _) => foodPlaceholder(Icons.restaurant_rounded));
  }
  return CachedNetworkImage(
    imageUrl: foto,
    fit: BoxFit.cover,
    errorWidget: (_, _, _) => foodPlaceholder(m.kategori == 'Minuman' ? Icons.local_cafe_rounded : Icons.restaurant_rounded),
  );
}

/// Bintang rating kecil.
Widget ratingStars(double rating, {int count = 0, double size = 12}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.star_rounded, color: Colors.amber, size: size),
      const SizedBox(width: 2),
      Text(rating.toStringAsFixed(1), style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: AppTheme.ink)),
      if (count > 0) Text(' ($count)', style: TextStyle(fontSize: size - 1, color: AppTheme.muted)),
    ],
  );
}

/// Halaman menu khusus customer — lihat & tambah ke keranjang (tanpa aksi admin).
class CustomerMenuPage extends StatefulWidget {
  const CustomerMenuPage({super.key});

  @override
  State<CustomerMenuPage> createState() => _CustomerMenuPageState();
}

class _CustomerMenuPageState extends State<CustomerMenuPage> {
  String _q = '';
  String _kategori = 'Semua';

  List<String> get _categories {
    final set = <String>{'Semua'};
    for (final m in AppStore.menus) {
      set.add(m.kategori);
    }
    return set.toList();
  }

  List<MenuItem> get _filtered {
    final q = _q.toLowerCase();
    return AppStore.menus.where((m) {
      final matchSearch = q.isEmpty ||
          m.nama.toLowerCase().contains(q) ||
          m.kategori.toLowerCase().contains(q) ||
          m.deskripsi.toLowerCase().contains(q);
      final matchCategory = _kategori == 'Semua' || m.kategori == _kategori;
      return matchSearch && matchCategory;
    }).toList();
  }

  void _addToCart(MenuItem m) {
    if (!m.tersedia || m.stok <= 0) {
      showInfo(context, '${m.nama} sedang habis.');
      return;
    }
    AppStore.addToCart(m);
    showCartAdded(context, m.nama);
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final isWide = MediaQuery.of(context).size.width > 700;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Menu Kantin', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        Text('Pilih menu favoritmu lalu tambahkan ke keranjang.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(hintText: 'Cari menu...', prefixIcon: Icon(Icons.search_rounded)),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final c in _categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _kategori == c,
                    onSelected: (_) => setState(() => _kategori = c),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          emptyState(icon: Icons.search_off_rounded, title: 'Menu tidak ditemukan', subtitle: 'Coba kata kunci atau kategori lain.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isWide ? 3 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) => _menuCard(list[i]),
          ),
      ],
    );
  }

  Widget _menuCard(MenuItem m) {
    final available = m.tersedia && m.stok > 0;
    final me = AppStore.currentUser;
    final isFav = me != null && AppStore.isFavorite(me.id, m.id);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MenuDetailPage(menu: m))).then((_) => setState(() {})),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  menuImage(m),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: () {
                        if (me != null) {
                          AppStore.toggleFavorite(me.id, m.id);
                          setState(() {});
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                        child: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: isFav ? AppTheme.error : AppTheme.muted, size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 2),
                  if (m.rating > 0) ratingStars(m.rating, count: m.ratingCount) else const SizedBox.shrink(),
                  const SizedBox(height: 2),
                  Text(rupiah(m.harga), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          available ? 'Stok: ${m.stok}' : 'Habis',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: available ? AppTheme.success : AppTheme.error),
                        ),
                      ),
                      IconButton(
                        onPressed: available ? () => _addToCart(m) : null,
                        icon: Icon(Icons.add_circle_rounded, color: available ? AppTheme.primary : AppTheme.muted),
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
