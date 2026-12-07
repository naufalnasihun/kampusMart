import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/storage.dart';
import '../app_models.dart';
import '../app_store.dart';
import 'api_service.dart';

class AuthService {
  final http.Client _client;
  AuthService({http.Client? client}) : _client = client ?? http.Client();

  String get _baseUrl => ApiConfig.baseUrl;

  String? _str(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  Future<AppUser> login({required String email, required String password}) async {
    // Mode demo lokal tanpa backend.
    if (ApiConfig.useMock) {
      try {
        final user = AppStore.users.firstWhere(
          (u) =>
              (u.email.toLowerCase() == email.toLowerCase() || u.identitas == email) &&
              u.password == password,
        );
        AppStore.currentUser = user;
        AppStorage.userJson = {
          'id': user.id,
          'name': user.nama,
          'email': user.email,
          'role': user.role.name,
          'nim': user.identitas,
          'kelas': user.kelas,
        };
        AppStorage.token = 'mock-token-${user.id}';
        return user;
      } catch (_) {
        throw Exception('Email/NIM atau password salah.');
      }
    }

    final res = await _client
        .post(
          Uri.parse('$_baseUrl/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(ApiConfig.timeout);

    dynamic data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {
      data = null;
    }
    if (res.statusCode != 200) {
      final message = (data is Map && data['message'] != null)
          ? data['message'].toString()
          : res.statusCode == 401
              ? 'Email/NIM atau password salah.'
              : 'Login gagal (${res.statusCode}).';
      throw ApiException(res.statusCode, message);
    }

    final payload = (data is Map && data['user'] is Map)
        ? Map<String, dynamic>.from(data['user'] as Map)
        : <String, dynamic>{};
    final token = _str(data is Map ? data['token'] : null);
    // Server mengirim id sebagai angka; konversi ke String agar tidak crash.
    final userId = _str(payload['id']);
    final userName = _str(payload['nama']);
    final userEmail = _str(payload['email']);
    final userRole = _str(payload['role']);
    final userNim = _str(payload['nim']);
    final userKelas = _str(payload['kelas']);
    final points = payload['points'] is num ? (payload['points'] as num).toInt() : 0;

    if (token == null || userId == null) throw const ApiException(0, 'Response login tidak valid.');

    final role = _parseRole(userRole ?? 'customer');
    final user = AppUser(
      id: userId,
      nama: userName ?? 'User',
      email: userEmail ?? email,
      password: password,
      role: role,
      identitas: userNim ?? '',
      kelas: userKelas,
      points: points,
    );

    AppStore.currentUser = user;
    AppStorage.userJson = {
      'id': userId,
      'name': user.nama,
      'email': user.email,
      'role': role.name,
      'nim': user.identitas,
      'kelas': user.kelas,
    };
    AppStorage.token = token;
    return user;
  }

  Future<void> register({
    required String nama,
    required String email,
    required String nim,
    required String password,
    String role = 'customer',
    String? kelas,
  }) async {
    if (ApiConfig.useMock) {
      final emailLower = email.trim().toLowerCase();
      final exists = AppStore.users.any((u) => u.email.toLowerCase() == emailLower || u.identitas == nim.trim());
      if (exists) throw Exception('Email atau NIM sudah terdaftar.');
      await AppStore.addUser(AppUser(
        id: 'u${DateTime.now().millisecondsSinceEpoch}',
        nama: nama.trim(),
        email: email.trim(),
        password: password,
        role: _parseRole(role),
        identitas: nim.trim(),
        kelas: (kelas == null || kelas.trim().isEmpty) ? null : kelas.trim(),
      ));
      return;
    }

    final res = await _client
        .post(
          Uri.parse('$_baseUrl/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'nama': nama,
            'email': email,
            'nim': nim,
            'password': password,
            'kelas': kelas,
          }),
        )
        .timeout(ApiConfig.timeout);

    if (res.statusCode == 201) return;
    dynamic data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {
      data = null;
    }
    final message = (data is Map && data['message'] != null)
        ? data['message'].toString()
        : 'Registrasi gagal (${res.statusCode}).';
    throw ApiException(res.statusCode, message);
  }

  Future<void> forgotPassword({required String email}) async {
    if (ApiConfig.useMock) {
      final key = email.trim().toLowerCase();
      final exists = AppStore.users.any(
        (u) => u.email.toLowerCase() == key || u.identitas.toLowerCase() == key,
      );
      if (!exists) throw Exception('Email tidak terdaftar.');
      return;
    }

    final res = await _client
        .post(
          Uri.parse('$_baseUrl/forgot-password'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email}),
        )
        .timeout(ApiConfig.timeout);

    if (res.statusCode == 200) return;
    dynamic data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {
      data = null;
    }
    final message = (data is Map && data['message'] != null)
        ? data['message'].toString()
        : 'Gagal mengirim kode (${res.statusCode}).';
    throw ApiException(res.statusCode, message);
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (ApiConfig.useMock) {
      // Demo lokal: kode 123456. Backend asli mengirim kode lewat email/log server.
      if (code.trim() != '123456') throw Exception('Kode tidak valid atau kedaluwarsa.');
      final ok = AppStore.resetPasswordByEmail(email, newPassword);
      if (!ok) throw Exception('Email tidak terdaftar.');
      return;
    }

    final res = await _client
        .post(
          Uri.parse('$_baseUrl/reset-password'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'code': code, 'newPassword': newPassword}),
        )
        .timeout(ApiConfig.timeout);

    if (res.statusCode == 200) return;
    dynamic data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {
      data = null;
    }
    final message = (data is Map && data['message'] != null)
        ? data['message'].toString()
        : 'Reset gagal (${res.statusCode}).';
    throw ApiException(res.statusCode, message);
  }

  Future<void> logout() async {
    await AppStorage.clear();
    AppStore.currentUser = null;
  }

  UserRole _parseRole(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'kasir':
        return UserRole.kasir;
      default:
        return UserRole.customer;
    }
  }
}
