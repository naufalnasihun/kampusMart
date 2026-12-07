import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../widgets/menu_picture.dart';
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
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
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
            itemBuilder: (_, i) => _menuItem(list[i], isAdmin: isAdmin),
          ),
      ],
    );
  }

  Widget _menuItem(MenuItem m, {required bool isAdmin}) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                menuPicture(
                  m,
                  placeholder: Container(
                    color: AppTheme.bg,
                    child: Icon(Icons.restaurant, color: AppTheme.muted),
                  ),
                ),
                if (isAdmin)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Edit menu & foto',
                        onPressed: () => _openForm(context, existing: m),
                        icon: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                        visualDensity: VisualDensity.compact,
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
                    if (!isAdmin)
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
      backgroundColor: AppTheme.surface,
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
  Uint8List? _previewBytes;
  bool _uploading = false;
  bool _saving = false;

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

  Future<void> _pickImage() async {
    if (_uploading) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1280,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    // Validasi ukuran (maks ~3MB setelah base64, tapi cek raw bytes juga).
    if (bytes.length > 4 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran gambar terlalu besar (maks 4MB)')),
        );
      }
      return;
    }

    setState(() {
      _previewBytes = bytes;
      _uploading = true;
    });

    try {
      final ext = picked.path.split('.').last.toLowerCase();
      final mime = ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg');
      final b64 = base64Encode(bytes);
      final dataUrl = 'data:$mime;base64,$b64';
      // Upload ke server (pada mode mock, data URL dikembalikan apa adanya).
      final url = await AppStore.uploadMenuImage(dataUrl);
      if (!mounted) return;
      setState(() => fotoC.text = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal upload: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _clearImage() {
    setState(() {
      fotoC.text = '';
      _previewBytes = null;
    });
  }

  Future<void> save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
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
    setState(() => _saving = true);
    try {
      if (widget.existing != null) {
        await AppStore.updateMenu(item);
      } else {
        await AppStore.addMenu(item);
      }
      if (!mounted) return;
      widget.onSaved();
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(raw.isEmpty ? 'Gagal menyimpan menu.' : raw)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = fotoC.text.trim().isNotEmpty;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Text(widget.existing == null ? 'Tambah Menu' : 'Edit Menu', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Foto Menu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
            const SizedBox(height: 8),
            // Preview & upload gambar
            Stack(
              children: [
                GestureDetector(
                  onTap: _uploading ? null : _pickImage,
                  child: Container(
                    width: double.infinity,
                    height: 160,
                    decoration: BoxDecoration(
                      color: AppTheme.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: _previewBytes != null
                        ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_previewBytes!, fit: BoxFit.cover))
                        : hasImage
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: menuImageSource(
                                  fotoC.text,
                                  placeholder: const Icon(Icons.image_not_supported_rounded),
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_rounded, size: 36, color: AppTheme.muted),
                                  const SizedBox(height: 6),
                                  Text('Tap untuk upload foto menu', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                                ],
                              ),
                  ),
                ),
                // Loading overlay saat upload
                if (_uploading)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                            SizedBox(height: 8),
                            Text('Mengupload...', style: TextStyle(color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Tombol hapus gambar
                if (hasImage && !_uploading)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: InkWell(
                      onTap: _clearImage,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(controller: fotoC, decoration: const InputDecoration(labelText: 'URL Foto (opsional)', hintText: 'atau biarkan kosong'), style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            TextFormField(controller: namaC, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 12),
            TextFormField(controller: hargaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga')),
            const SizedBox(height: 12),
            TextFormField(controller: stokC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok Tersedia')),
            const SizedBox(height: 12),
            SwitchListTile(title: const Text('Tersedia'), value: tersedia, onChanged: (v) => setState(() => tersedia = v)),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: FilledButton(
                onPressed: (_uploading || _saving) ? null : save,
                child: (_uploading || _saving)
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
