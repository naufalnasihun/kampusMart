import 'package:flutter/material.dart';
import 'app_theme.dart';
import '../app_store.dart';

void showSuccess(BuildContext c, String msg) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppTheme.success,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    content: Row(children: [const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20), const SizedBox(width: 10), Expanded(child: Text(msg, style: const TextStyle(color: Colors.white)))]),
  ));
}

void showError(BuildContext c, String msg) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppTheme.error,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    content: Row(children: [const Icon(Icons.error_rounded, color: Colors.white, size: 20), const SizedBox(width: 10), Expanded(child: Text(msg, style: const TextStyle(color: Colors.white)))]),
  ));
}

/// Snackbar hijau khusus saat menu ditambahkan ke keranjang.
/// Menampilkan jumlah item & total belanja, dan bisa diklik untuk langsung ke tab Keranjang.
void showCartAdded(BuildContext c, String itemName) {
  final count = AppStore.cart.fold<int>(0, (s, ci) => s + ci.qty);
  final total = AppStore.cart.fold<int>(0, (s, ci) => s + ci.menu.harga * ci.qty);
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppTheme.success,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    duration: const Duration(seconds: 4),
    content: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => AppStore.customerTab.value = 3,
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$itemName ditambahkan • $count item • ${rupiah(total)}',
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
        ],
      ),
    ),
    action: SnackBarAction(
      label: 'Keranjang',
      textColor: Colors.white,
      onPressed: () => AppStore.customerTab.value = 3,
    ),
  ));
}

void showInfo(BuildContext c, String msg) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppTheme.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    content: Text(msg, style: const TextStyle(color: Colors.white)),
  ));
}

Future<bool> confirmDelete(BuildContext c, {required String title, required String body}) async {
  final v = await showDialog<bool>(
    context: c,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      content: Text(body, style: TextStyle(color: AppTheme.muted, fontSize: 13.5)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return v == true;
}

String rupiah(int v) {
  final s = v.toString();
  final buf = StringBuffer();
  int c = 0;
  for (int i = s.length - 1; i >= 0; i--) {
    buf.write(s[i]);
    c++;
    if (c == 3 && i != 0) { buf.write('.'); c = 0; }
  }
  return 'Rp ${buf.toString().split('').reversed.join()}';
}

/// Empty state konsisten — tidak overflow, center, maxWidth
Widget emptyState({required IconData icon, required String title, required String subtitle, Widget? action}) {
  return Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.line)),
              child: Icon(icon, size: 28, color: AppTheme.primary),
            ),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.ink)),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 13, height: 1.4)),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    ),
  );
}

Widget badgeRole(String label) {
  Color bg, fg, bd;
  switch (label) {
    case 'Admin': bg = const Color(0xFFEFF6FF); fg = const Color(0xFF1D4ED8); bd = const Color(0xFFBFDBFE); break;
    case 'Kasir': bg = const Color(0xFFFEF3C7); fg = const Color(0xFF92400E); bd = const Color(0xFFFDE68A); break;
    default: bg = const Color(0xFFECFDF5); fg = const Color(0xFF065F46); bd = const Color(0xFFA7F3D0);
  }
  return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: bd)), child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg)));
}

Widget badgeStatus(String label) {
  Color bg, fg, bd;
  switch (label) {
    case 'Menunggu': bg = const Color(0xFFFFFBEB); fg = const Color(0xFF92400E); bd = const Color(0xFFFDE68A); break;
    case 'Diproses': bg = const Color(0xFFEFF6FF); fg = const Color(0xFF1D4ED8); bd = const Color(0xFFBFDBFE); break;
    case 'Siap Diambil': bg = const Color(0xFFECFDF5); fg = const Color(0xFF15803D); bd = const Color(0xFFBBF7D0); break;
    default: bg = const Color(0xFFF1F5F9); fg = const Color(0xFF334155); bd = const Color(0xFFE2E8F0);
  }
  return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: bd)), child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg)));
}

/// Loading terpusat
Widget loadingCenter({String? label}) {
  return Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6)),
      if (label != null) ...[const SizedBox(height: 10), Text(label, style: TextStyle(color: AppTheme.muted, fontSize: 13))],
    ]),
  );
}

/// Placeholder gambar makanan
Widget foodPlaceholder(IconData icon, {double size = 28}) {
  return Container(
    color: AppTheme.primarySoft,
    child: Center(child: Icon(icon, color: AppTheme.primary, size: size)),
  );
}
