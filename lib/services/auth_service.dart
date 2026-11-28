import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/storage.dart';
import '../app_models.dart';
import '../app_store.dart';

class AuthService {
  final String _baseUrl = ApiConfig.baseUrl;

  Future<AppUser> login({required String email, required String password}) async {
    // Mode demo lokal tanpa backend.
    if (ApiConfig.useMock) {
      try {
        final user = AppStore.users.firstWhere((u) => (u.email.toLowerCase() == email.toLowerCase() || u.identitas == email) && u.password == password);
        AppStore.currentUser = user;
        AppStorage.userJson = {'id': user.id, 'name': user.nama, 'email': user.email, 'role': user.role.name, 'nim': user.identitas, 'kelas': user.kelas};
        AppStorage.token = 'mock-token-${user.id}';
        return user;
      } catch (_) {
        throw Exception('Email/NIM atau password salah.');
      }
    }
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final token = data['token'] as String?;
        final userId = data['user']['id'] as String?;
        final userName = data['user']['nama'] as String?;
        final userEmail = data['user']['email'] as String?;
        final userRole = data['user']['role'] as String?;
        final userNim = data['user']['nim'] as String?;
        final userKelas = data['user']['kelas'] as String?;

        if (token == null || userId == null) throw Exception('Response invalid.');

        final role = _parseRole(userRole ?? 'customer');
        final user = AppUser(
          id: userId,
          nama: userName ?? 'User',
          email: userEmail ?? email,
          password: password,
          role: role,
          identitas: userNim ?? '',
          kelas: userKelas,
        );

        AppStore.currentUser = user;
        AppStorage.userJson = {'id': userId, 'name': userName, 'email': userEmail, 'role': userRole, 'nim': userNim, 'kelas': userKelas};
        AppStorage.token = token;
        return user;
      } else if (res.statusCode == 401) {
        throw Exception('Email atau password salah.');
      } else {
        throw Exception('Login gagal: ${res.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException')) throw Exception('Tidak bisa terhubung ke server.');
      rethrow;
    }
  }

  Future<void> register({required String nama, required String email, required String nim, required String password, String role = 'customer', String? kelas}) async {
    if (ApiConfig.useMock) {
      final emailLower = email.trim().toLowerCase();
      final exists = AppStore.users.any((u) => u.email.toLowerCase() == emailLower || u.identitas == nim.trim());
      if (exists) throw Exception('Email atau NIM sudah terdaftar.');
      AppStore.addUser(AppUser(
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
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nama': nama, 'email': email, 'nim': nim, 'password': password, 'role': role, 'kelas': kelas}),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 201) {
        return; // sukses
      } else if (res.statusCode == 400) {
        final data = jsonDecode(res.body);
        throw Exception(data['message'] ?? 'Email sudah terdaftar.');
      } else {
        throw Exception('Registrasi gagal: ${res.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException')) throw Exception('Tidak bisa terhubung ke server.');
      rethrow;
    }
  }

  Future<void> forgotPassword({required String email}) async {
    if (ApiConfig.useMock) {
      final key = email.trim().toLowerCase();
      final exists = AppStore.users.any((u) => u.email.toLowerCase() == key || u.identitas.toLowerCase() == key);
      if (!exists) throw Exception('Email tidak terdaftar.');
      return;
    }
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        return;
      } else if (res.statusCode == 404) {
        throw Exception('Email tidak terdaftar.');
      } else {
        throw Exception('Gagal mengirim code: ${res.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException')) throw Exception('Tidak bisa terhubung ke server.');
      rethrow;
    }
  }

  Future<void> resetPassword({required String email, required String code, required String newPassword}) async {
    if (ApiConfig.useMock) {
      // Demo: kode yang diterima adalah 123456.
      if (code.trim() != '123456') throw Exception('Kode tidak valid atau kedaluwarsa.');
      final ok = AppStore.resetPasswordByEmail(email, newPassword);
      if (!ok) throw Exception('Email tidak terdaftar.');
      return;
    }
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'code': code, 'newPassword': newPassword}),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        return;
      } else if (res.statusCode == 400) {
        final data = jsonDecode(res.body);
        throw Exception(data['message'] ?? 'Code tidak valid atau expired.');
      } else {
        throw Exception('Reset gagal: ${res.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException')) throw Exception('Tidak bisa terhubung ke server.');
      rethrow;
    }
  }

  Future<void> logout() async {
    await AppStorage.clear();
    AppStore.currentUser = null;
  }

  UserRole _parseRole(String role) {
    switch (role.toLowerCase()) {
      case 'admin': return UserRole.admin;
      case 'kasir': return UserRole.kasir;
      default: return UserRole.customer;
    }
  }
}
