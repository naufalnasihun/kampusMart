import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan lokal aplikasi.
///
/// Token autentikasi disimpan di secure storage platform (Keychain/Keystore),
/// bukan di [SharedPreferences]. Data non-rahasia (profil, menu, pesanan)
/// tetap memakai [SharedPreferences].
class AppStorage {
  static SharedPreferences? _prefs;
  static const FlutterSecureStorage _secure = FlutterSecureStorage();
  static const String _tokenKey = 'auth_token';

  /// Token di memori agar getter tetap sinkron untuk header HTTP.
  static String? _memToken;
  static Map<String, dynamic>? _memUser;
  static bool _secureReady = false;

  /// [useSecureStorage] hanya dimatikan oleh test yang tidak punya platform
  /// channel secure storage. Aplikasi selalu memakai nilai default `true`.
  ///
  /// Semua operasi secure storage diberi timeout 3 detik. Pada beberapa device
  /// Android, Keystore bisa macet tanpa melempar exception; timeout mencegah
  /// aplikasi stuck di splash selamanya.
  static Future<void> init({bool useSecureStorage = true}) async {
    _prefs = await SharedPreferences.getInstance();
    _secureReady = false;

    // Migrasi token lama dari SharedPreferences (versi sebelum secure storage).
    final legacyToken = _prefs?.getString('token');
    if (!useSecureStorage) {
      _memToken = legacyToken;
      await _prefs?.remove('token');
      return;
    }

    try {
      final stored = await _secure
          .read(key: _tokenKey)
          .timeout(const Duration(seconds: 3));
      if (stored != null && stored.isNotEmpty) {
        _memToken = stored;
      } else if (legacyToken != null && legacyToken.isNotEmpty) {
        await _secure
            .write(key: _tokenKey, value: legacyToken)
            .timeout(const Duration(seconds: 3));
        _memToken = legacyToken;
      }
      _secureReady = true;
    } catch (_) {
      // Perangkat/plugin tidak mendukung secure storage, atau timeout.
      // Jangan simpan token ke SharedPreferences; token hanya berlaku untuk
      // sesi berjalan.
      if (_memToken == null && legacyToken != null && legacyToken.isNotEmpty) {
        _memToken = legacyToken;
      }
    } finally {
      // Token lama tidak boleh tertinggal di plaintext.
      await _prefs?.remove('token');
    }
  }

  static String? get token => _memToken;
  static set token(String? v) {
    _memToken = v;
    if (!_secureReady) {
      // Jangan pernah menulis token ke SharedPreferences.
      _prefs?.remove('token');
      return;
    }
    unawaited(_writeSecureToken(v));
  }

  static Future<void> _writeSecureToken(String? v) async {
    try {
      if (v == null || v.isEmpty) {
        await _secure.delete(key: _tokenKey);
      } else {
        await _secure.write(key: _tokenKey, value: v);
      }
    } catch (_) {
      // Gagal menulis secure storage tidak boleh membuat login crash.
    }
  }

  static Map<String, dynamic>? get userJson {
    if (_memUser != null) return _memUser;
    final s = _prefs?.getString('user_json');
    if (s == null) return null;
    try {
      final decoded = jsonDecode(s);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static set userJson(Map<String, dynamic>? v) {
    _memUser = v;
    if (v == null) {
      _prefs?.remove('user_json');
    } else {
      _prefs?.setString('user_json', jsonEncode(v));
    }
  }

  static Future<void> clear() async {
    _memToken = null;
    _memUser = null;
    if (_secureReady) {
      try {
        await _secure.delete(key: _tokenKey);
      } catch (_) {
        // Secure storage gagal dihapus; token di memori tetap sudah dibuang.
      }
    }
    await _prefs?.remove('token');
    await _prefs?.remove('user_json');
  }

  // Akses generik untuk persistensi data aplikasi (user, menu, pesanan, chat, keranjang).
  static String? getString(String key) => _prefs?.getString(key);
  static void setString(String key, String value) => _prefs?.setString(key, value);
}
