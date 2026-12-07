import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import 'customer_menu_page.dart' show menuImage, ratingStars;

class MenuDetailPage extends StatefulWidget {
  final MenuItem menu;
  const MenuDetailPage({super.key, required this.menu});

  @override
  State<MenuDetailPage> createState() => _MenuDetailPageState();
}

class _MenuDetailPageState extends State<MenuDetailPage> {
  int _qty = 1;
  int _rating = 5;
  final TextEditingController _commentC = TextEditingController();

  Future<void> _submitReview() async {
    final me = AppStore.currentUser;
    if (me == null) return;
    final r = Review(
      id: 'r${DateTime.now().millisecondsSinceEpoch}',
      menuId: widget.menu.id,
      userId: me.id,
      userName: me.nama,
      rating: _rating,
      comment: _commentC.text.trim(),
      waktu: DateTime.now(),
    );
    try {
      await AppStore.addReview(r);
      if (!mounted) return;
      _commentC.clear();
      showSuccess(context, 'Ulasan terkirim, terima kasih!');
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
      showError(context, raw.isEmpty ? 'Gagal mengirim ulasan.' : raw);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.menu;
    final available = m.tersedia && m.stok > 0;
    final reviews = AppStore.reviewsFor(m.id);
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: Text(m.nama)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 200,
            child: ClipRRect(borderRadius: BorderRadius.circular(16), child: menuImage(m)),
          ),
          const SizedBox(height: 16),
          Text(m.nama, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22)),
          const SizedBox(height: 4),
          Text(m.kategori, style: TextStyle(color: AppTheme.muted, fontSize: 13)),
          const SizedBox(height: 8),
          if (m.rating > 0) ratingStars(m.rating, count: m.ratingCount, size: 16),
          const SizedBox(height: 12),
          Text(m.deskripsi, style: const TextStyle(fontSize: 14, height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Text(rupiah(m.harga), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w900, fontSize: 22)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: available ? AppTheme.success.withValues(alpha: 0.12) : AppTheme.error.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)), child: Text(available ? 'Tersedia' : 'Habis', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: available ? AppTheme.success : AppTheme.error))),
          ]),
          const SizedBox(height: 4),
          Text('Stok: ${m.stok}', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
            Text('$_qty', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22)),
            IconButton(onPressed: available && _qty < m.stok ? () => setState(() => _qty++) : null, icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primary)),
          ]),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: available
                ? () {
                    for (var i = 0; i < _qty; i++) {
                      AppStore.addToCart(m);
                    }
                    showCartAdded(context, '$_qty x ${m.nama}');
                    Navigator.pop(context);
                  }
                : null,
            icon: const Icon(Icons.shopping_cart_rounded),
            label: const Text('Tambah ke Keranjang'),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),
          // Form ulasan
          Text('Beri Ulasan', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (int i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => _rating = i),
                  icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_border_rounded, color: Colors.amber, size: 30),
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
          TextField(
            controller: _commentC,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Bagaimana menurutmu menu ini?', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _submitReview, child: const Text('Kirim Ulasan')),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          Text('Ulasan Pelanggan (${reviews.length})', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 12),
          if (reviews.isEmpty)
            Text('Belum ada ulasan. Jadilah yang pertama!', style: TextStyle(color: AppTheme.muted, fontSize: 13))
          else
            for (final r in reviews)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(radius: 14, backgroundColor: AppTheme.primary, child: Text(r.userName.isNotEmpty ? r.userName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
                          const SizedBox(width: 8),
                          Expanded(child: Text(r.userName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                          ratingStars(r.rating.toDouble(), size: 13),
                        ],
                      ),
                      if (r.comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(r.comment, style: const TextStyle(fontSize: 13, height: 1.4)),
                      ],
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
