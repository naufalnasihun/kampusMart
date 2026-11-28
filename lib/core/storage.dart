import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AppStorage {
  static SharedPreferences? _prefs;
  static String? _memToken; // fallback jika prefs belum ready
  static Map<String, dynamic>? _memUser;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static String? get token => _prefs?.getString('token') ?? _memToken;
  static set token(String? v) {
    _memToken = v;
    if (v == null) {
      _prefs?.remove('token');
    } else {
      _prefs?.setString('token', v);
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
    await _prefs?.remove('token');
    await _prefs?.remove('user_json');
  }

  // Akses generik untuk persistensi data aplikasi (user, menu, pesanan, chat, keranjang).
  static String? getString(String key) => _prefs?.getString(key);
  static void setString(String key, String value) => _prefs?.setString(key, value);
}
