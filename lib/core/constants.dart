/// Konfigurasi backend aplikasi.
///
/// Secara default aplikasi berjalan ONLINE memakai backend produksi (Railway),
/// supaya data sinkron antar perangkat (HP customer ↔ laptop kasir).
///
/// Override saat development:
/// - Backend lokal: --dart-define=API_BASE_URL=http://localhost:3000/api
///   (emulator Android: http://10.0.2.2:3000/api)
/// - Mode demo offline (tanpa backend): --dart-define=USE_MOCK=true
class ApiConfig {
  static const String _prodBaseUrl =
      'https://kampusmart-api-production.up.railway.app/api';

  /// `true` = mode demo lokal; data hanya tersimpan di perangkat ini.
  /// Default `false` (online). Paksa demo: --dart-define=USE_MOCK=true
  static const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);

  static String get baseUrl {
    // override via --dart-define=API_BASE_URL=https://...
    const fromDefine = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (fromDefine.isNotEmpty) return fromDefine;
    return _prodBaseUrl;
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
