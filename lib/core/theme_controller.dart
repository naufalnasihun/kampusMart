import 'package:flutter/foundation.dart';
import 'storage.dart';

/// Mengelola mode tema aplikasi (terang/gelap) dan menyimpannya secara lokal.
///
/// Widget dapat mendengarkan [instance] untuk membangun ulang saat mode berubah.
class ThemeController extends ValueNotifier<bool> {
  ThemeController._() : super(false);

  static final ThemeController instance = ThemeController._();

  static const _kThemeDark = 'theme_dark';

  /// Muat preferensi tersimpan. Panggil sekali setelah [AppStorage.init].
  void load() {
    value = AppStorage.getString(_kThemeDark) == 'true';
  }

  /// Aktifkan/nonaktifkan mode gelap lalu simpan preferensinya.
  void toggle(bool dark) {
    value = dark;
    AppStorage.setString(_kThemeDark, dark ? 'true' : 'false');
  }
}
