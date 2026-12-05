import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../features/orders/order_detail_page.dart';
import 'menu_detail_page.dart';


class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  String _search = '';
  String _category = 'Semua';

  List<String> get _categories {
    final set = <String>{'Semua'};
    for (final m in AppStore.menus) {
      set.add(m.kategori);
    }
    return set.toList();
  }

  List<MenuItem> get _filteredMenus {
    final q = _search.toLowerCase();
    return AppStore.menus.where((m) {
      final matchSearch = q.isEmpty ||
          m.nama.toLowerCase().contains(q) ||
          m.kategori.toLowerCase().contains(q) ||
          m.deskripsi.toLowerCase().contains(q);
      final matchCategory = _category == 'Semua' || m.kategori == _category;
      return matchSearch && matchCategory;
    }).toList();
  }

  List<Pesanan> get _activeOrders {
    final user = AppStore.currentUser;
    if (user == null) return [];
    return AppStore.pesanans
        .where((p) => p.userId == user.id && p.status != OrderStatus.selesai)
        .toList();
  }

  List<MenuItem> get _recommendations {
    return AppStore.menus.where((m) => m.tersedia && m.stok > 0).take(6).toList();
  }

  void _addToCart(MenuItem m) {
    if (!m.tersedia || m.stok <= 0) {
      showInfo(context, '${m.nama} sedang habis.');
      return;
    }
    AppStore.addToCart(m);
    showCartAdded(context, m.nama);
  }

  void _openDetail(MenuItem m) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MenuDetailPage(menu: m)),
    );
  }

// Di _menuCard
  Widget _menuCard(MenuItem m) {
    final available = m.tersedia && m.stok > 0;
    final isFav = AppStore.isFavorite(AppStore.currentUser?.id ?? '', m.id);
    final icon = m.kategori == 'Minuman' ? Icons.local_cafe_rounded : Icons.restaurant_rounded;
    return Card(
      child: Stack(
        children: [
          InkWell(
            onTap: () => _openDetail(m),
            borderRadius: BorderRadius.circular(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: m.fotoUrl != null
                      ? Image.network(
                          m.fotoUrl!,
                          fit: BoxFit.cover,
                          loadingBuilder: (_, child, progress) => progress == null ? child : foodPlaceholder(icon),
                          errorBuilder: (_, _, _) => foodPlaceholder(icon),
                        )
                      : foodPlaceholder(icon),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(rupiah(m.harga), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800, fontSize: 13)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              available ? 'Stok: ${m.stok}' : 'Habis',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: available ? AppTheme.success : AppTheme.error,
                              ),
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
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: isFav ? AppTheme.error : AppTheme.muted, size: 20),
              onPressed: () {
                setState(() {
                  AppStore.toggleFavorite(AppStore.currentUser?.id ?? '', m.id);
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AppStore.currentUser;
    final menus = _filteredMenus;
    final activeOrders = _activeOrders;
    final recommendations = _recommendations;
    final points = user?.points ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Greeting
        Text('Selamat datang, ${user?.nama ?? 'Mahasiswa'} 👋', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 2),
        Text('Mau pesan apa hari ini?', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
        const SizedBox(height: 14),

        // Poin loyalti card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.primaryDark, AppTheme.primary]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.stars_rounded, color: Colors.amber, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Poin Loyalti', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('$points', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 26)),
                        const SizedBox(width: 4),
                        Text('poin', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                        const SizedBox(width: 10),
                        Text('≈ ${rupiah(points * 10)}', style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: '1 poin = Rp10 diskon. Tukarkan di halaman checkout.',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(999)),
                  child: const Text('Info', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Search
        TextField(
          onChanged: (v) => setState(() => _search = v),
          decoration: InputDecoration(
            hintText: 'Cari makanan atau minuman...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: AppTheme.surface,
          ),
        ),
        const SizedBox(height: 14),

        // Promo banner
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🍗 Lapar? Yuk pesan sekarang!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 6),
              const Text('Pilih menu favoritmu dan ambil tanpa antre lama.', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Categories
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
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Pesanan Aktif
        if (activeOrders.isNotEmpty) ...[
          const Text('Pesanan Aktif', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 10),
          for (final p in activeOrders)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.receipt_long_rounded, color: AppTheme.primary),
                ),
                title: Text(p.nomor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                subtitle: Text('${p.items.length} item • ${rupiah(p.total)}'),
                trailing: badgeStatus(statusLabel(p.status)),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => OrderDetailPage(pesanan: p)),
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],

        // Menu Populer
        Row(
          children: [
            const Text('Menu Populer', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const Spacer(),
            TextButton(
              onPressed: () {},
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (menus.isEmpty)
          emptyState(icon: Icons.search_off_rounded, title: 'Menu tidak ditemukan', subtitle: 'Coba kata kunci lain.')
        else
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
            children: menus.map(_menuCard).toList(),
          ),
        const SizedBox(height: 16),

        // Rekomendasi
        if (recommendations.isNotEmpty) ...[
          const Text('Rekomendasi Untukmu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 10),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recommendations.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (ctx, i) {
                final m = recommendations[i];
                return SizedBox(
                  width: 140,
                  child: Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: foodPlaceholder(Icons.restaurant_rounded)),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                              Text(rupiah(m.harga), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Info Kantin
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nongkrongin Univ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 6),
                Row(children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.success, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  const Text('Buka', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.success)),
                ]),
                const SizedBox(height: 6),
                Text('Jam: 08.00 – 21.00', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                Text('Lokasi: Kantin Kampus', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
