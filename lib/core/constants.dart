import 'package:flutter/foundation.dart';

/// Base URL Laravel — ganti sesuai env.
/// Emulator Android: 10.0.2.2 , device fisik: IP LAN, prod: https://api.domain
class ApiConfig {
  /// `true` = demo lokal tanpa backend (default).
  /// Pakai server Node.js dengan: flutter run --dart-define=USE_API=true
  static const bool useMock = !bool.fromEnvironment('USE_API', defaultValue: false);

  static String get baseUrl {
    // override via --dart-define=API_BASE_URL=https://...
    const fromDefine = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (fromDefine.isNotEmpty) return fromDefine;
    if (kIsWeb) return 'http://localhost:3000/api';
    // default: coba localhost; di Android emulator ganti ke 10.0.2.2
    return 'http://10.0.2.2:3000/api';
  }

  /// URL server tanpa suffix `/api` — untuk koneksi Socket.IO.
  static String get socketUrl {
    final url = baseUrl;
    return url.endsWith('/api') ? url.substring(0, url.length - 4) : url;
  }

  static const timeout = Duration(seconds: 15);
}

/// Spacing kelipatan 4
class Spacing {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 20, xxl = 24, xxxl = 32;
}
