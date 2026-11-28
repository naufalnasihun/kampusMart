import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

class AdminMenus extends StatefulWidget {
  const AdminMenus({super.key});
  @override
  State<AdminMenus> createState() => _AdminMenusState();
}

class _AdminMenusState extends State<AdminMenus> {
  String _q = '';
  String? _catFilter;

  List<MenuItem> get _filtered {
    return AppStore.menus.where((m) {
      if (_catFilter != null && m.kategori != _catFilter) return false;
      if (_q.isNotEmpty && !m.nama.toLowerCase().contains(_q.toLowerCase())) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final isAdmin = AppStore.currentUser?.role == UserRole.admin;
    final isWide = MediaQuery.of(context).size.width > 700;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Daftar Menu', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20))),
            if (isAdmin)
              FilledButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah Menu'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isAdmin
              ? 'Kelola menu kantin: tambah, edit, stok, dan status ketersediaan.'
              : 'Lihat menu kantin — tambahkan ke keranjang untuk pemesanan.',
          style: const TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(hintText: 'Cari menu...', prefixIcon: Icon(Icons.search_rounded), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            const SizedBox(width: 10),
            DropdownButton<String?>(
              value: _catFilter,
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua')),
                ...['Makanan', 'Minuman', 'Snack'].map((c) => DropdownMenuItem(value: c, child: Text(c))),
              ],
              onChanged: (v) => setState(() => _catFilter = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          emptyState(icon: Icons.restaurant_menu_rounded, title: 'Menu tidak ditemukan', subtitle: 'Coba ubah pencarian atau filter kategori.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isWide ? 3 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.82,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) => _menuItem(list[i]),
          ),
      ],
    );
  }

  Widget _menuItem(MenuItem m) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: CachedNetworkImage(
              imageUrl: m.fotoUrl ?? '',
              fit: BoxFit.cover,
              errorWidget: (_, _, _) => Container(color: AppTheme.bg, child: const Icon(Icons.restaurant, color: AppTheme.muted)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(m.nama, style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: m.tersedia ? (m.stok > 0 ? AppTheme.success : AppTheme.error).withValues(alpha: 0.12) : AppTheme.line.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        m.stok > 0 ? 'Stok: ${m.stok}' : 'Habis',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: m.stok > 0 ? AppTheme.success : AppTheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(rupiah(m.harga), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800)),
                    InkWell(
                      onTap: () {
                        if (m.stok > 0) {
                          AppStore.addToCart(m);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Menu ditambahkan ke keranjang')));
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Menu Habis!')));
                        }
                      },
                      child: const Icon(Icons.add_shopping_cart, color: AppTheme.primary, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  void _openForm(BuildContext c, {MenuItem? existing}) {
    showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom), child: _MenuForm(existing: existing, onSaved: () => setState(() {}))),
    );
  }
}

class _MenuForm extends StatefulWidget {
  final MenuItem? existing;
  final VoidCallback onSaved;
  const _MenuForm({this.existing, required this.onSaved});
  @override
  State<_MenuForm> createState() => _MenuFormState();
}

class _MenuFormState extends State<_MenuForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController namaC, hargaC, descC, fotoC, stokC;
  String kategori = 'Makanan';
  bool tersedia = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    namaC = TextEditingController(text: e?.nama ?? '');
    hargaC = TextEditingController(text: e != null ? e.harga.toString() : '');
    descC = TextEditingController(text: e?.deskripsi ?? '');
    fotoC = TextEditingController(text: e?.fotoUrl ?? '');
    stokC = TextEditingController(text: e != null ? e.stok.toString() : '10');
    kategori = e?.kategori ?? 'Makanan';
    tersedia = e?.tersedia ?? true;
  }

  void save() {
    if (!_formKey.currentState!.validate()) return;
    final harga = int.tryParse(hargaC.text.trim()) ?? 0;
    final stok = int.tryParse(stokC.text.trim()) ?? 0;
    final item = MenuItem(
      id: widget.existing?.id ?? 'm${DateTime.now().millisecondsSinceEpoch}',
      nama: namaC.text.trim(),
      harga: harga,
      deskripsi: descC.text.trim(),
      kategori: kategori,
      tersedia: tersedia && stok > 0,
      stok: stok,
      fotoUrl: fotoC.text.trim().isEmpty ? null : fotoC.text.trim(),
    );
    if (widget.existing != null) {
      AppStore.updateMenu(item);
    } else {
      AppStore.addMenu(item);
    }
    widget.onSaved();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const Text('Edit Menu & Stok', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 16),
            TextFormField(controller: namaC, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 12),
            TextFormField(controller: hargaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga')),
            const SizedBox(height: 12),
            TextFormField(controller: stokC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok Tersedia')),
            const SizedBox(height: 12),
            SwitchListTile(title: const Text('Tersedia'), value: tersedia, onChanged: (v) => setState(() => tersedia = v)),
            const SizedBox(height: 16),
            SizedBox(height: 48, child: FilledButton(onPressed: save, child: const Text('Simpan'))),
          ],
        ),
      ),
    );
  }
}
