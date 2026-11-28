import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../app_models.dart';

/// Klien REST untuk mode backend nyata ([ApiConfig.useMock] == false).
/// Semua endpoint mengikuti kontrak di `server/server.js`.
class ApiService {
  final String _baseUrl = ApiConfig.baseUrl;
  static const Map<String, String> _headers = {'Content-Type': 'application/json'};
  static const Duration _timeout = Duration(seconds: 10);
  static final RegExp _objectId = RegExp(r'^[0-9a-fA-F]{24}$');

  List<Map<String, dynamic>> _decodeList(String body) =>
      (jsonDecode(body) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  // --- Baca ---
  Future<List<MenuItem>> fetchMenus() async {
    final res = await http.get(Uri.parse('$_baseUrl/menus')).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Gagal memuat menu (${res.statusCode}).');
    return _decodeList(res.body).map(_menuFromApi).toList();
  }

  Future<List<AppUser>> fetchUsers() async {
    final res = await http.get(Uri.parse('$_baseUrl/users')).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Gagal memuat pengguna (${res.statusCode}).');
    return _decodeList(res.body).map(_userFromApi).toList();
  }

  Future<List<Pesanan>> fetchOrders() async {
    final res = await http.get(Uri.parse('$_baseUrl/orders')).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Gagal memuat pesanan (${res.statusCode}).');
    return _decodeList(res.body).map(_orderFromApi).toList();
  }

  // --- Tulis ---
  Future<void> createOrder(Pesanan p) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/orders'),
      headers: _headers,
      body: jsonEncode({
        'nomor': p.nomor,
        'userId': p.userId,
        'customerNama': p.customerNama,
        'nim': p.nim,
        'username': p.username,
        'kelas': p.kelas,
        'items': p.items.map((e) => e.toJson()).toList(),
        'totalHarga': p.total,
        'status': p.status.name,
        'paymentMethod': p.metodeBayar,
      }),
    ).timeout(_timeout);
    if (res.statusCode != 201) throw Exception('Gagal menyimpan pesanan (${res.statusCode}).');
  }

  Future<void> updateOrderStatus(String id, OrderStatus status) async {
    final res = await http.put(
      Uri.parse('$_baseUrl/orders/$id/status'),
      headers: _headers,
      body: jsonEncode({'status': status.name}),
    ).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Gagal memperbarui status (${res.statusCode}).');
  }

  Future<void> register({required String nama, required String email, required String nim, required String password, required String role, String? kelas}) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/register'),
      headers: _headers,
      body: jsonEncode({'nama': nama, 'email': email, 'nim': nim, 'password': password, 'role': role, 'kelas': kelas}),
    ).timeout(_timeout);
    if (res.statusCode != 201) throw Exception('Gagal menambah pengguna (${res.statusCode}).');
  }

  Future<void> updateUser(AppUser u) async {
    final res = await http.put(
      Uri.parse('$_baseUrl/users/${u.id}'),
      headers: _headers,
      body: jsonEncode({'nama': u.nama, 'email': u.email, 'nim': u.identitas, 'role': u.role.name, 'kelas': u.kelas, 'password': u.password}),
    ).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Gagal memperbarui pengguna (${res.statusCode}).');
  }

  Future<void> deleteUser(String id) async {
    final res = await http.delete(Uri.parse('$_baseUrl/users/$id')).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Gagal menghapus pengguna (${res.statusCode}).');
  }

  Future<void> saveMenu(MenuItem m) async {
    final body = jsonEncode({
      'nama': m.nama,
      'kategori': m.kategori,
      'harga': m.harga,
      'deskripsi': m.deskripsi,
      'stok': m.stok,
      'tersedia': m.tersedia,
      'gambar': m.fotoUrl,
    });
    final isRemote = _objectId.hasMatch(m.id);
    final res = isRemote
        ? await http.put(Uri.parse('$_baseUrl/menus/${m.id}'), headers: _headers, body: body).timeout(_timeout)
        : await http.post(Uri.parse('$_baseUrl/menus'), headers: _headers, body: body).timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Gagal menyimpan menu (${res.statusCode}).');
    }
  }

  Future<void> deleteMenu(String id) async {
    if (!_objectId.hasMatch(id)) return; // id lokal, belum tersimpan di server
    final res = await http.delete(Uri.parse('$_baseUrl/menus/$id')).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Gagal menghapus menu (${res.statusCode}).');
  }

  // --- Pemetaan JSON server -> model lokal ---
  MenuItem _menuFromApi(Map<String, dynamic> j) => MenuItem(
        id: (j['_id'] ?? j['id']).toString(),
        nama: j['nama'] ?? '',
        harga: (j['harga'] as num?)?.toInt() ?? 0,
        deskripsi: j['deskripsi'] ?? '',
        kategori: j['kategori'] ?? 'Makanan',
        tersedia: j['tersedia'] ?? true,
        fotoUrl: j['gambar'],
        stok: (j['stok'] as num?)?.toInt() ?? 0,
      );

  AppUser _userFromApi(Map<String, dynamic> j) => AppUser(
        id: (j['_id'] ?? j['id']).toString(),
        nama: j['nama'] ?? '',
        email: j['email'] ?? '',
        password: '',
        role: UserRole.values.firstWhere((r) => r.name == j['role'], orElse: () => UserRole.customer),
        identitas: j['nim'] ?? '',
        kelas: j['kelas'],
      );

  Pesanan _orderFromApi(Map<String, dynamic> j) => Pesanan(
        id: (j['_id'] ?? j['id']).toString(),
        nomor: j['nomor'] ?? '',
        customerId: '',
        userId: j['userId'] ?? '',
        customerNama: j['customerNama'] ?? '',
        nim: j['nim'] ?? '',
        username: j['username'] ?? '',
        kelas: j['kelas'],
        waktu: DateTime.tryParse(j['createdAt'] ?? '')?.toLocal() ?? DateTime.now(),
        items: ((j['items'] as List?) ?? const [])
            .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        status: OrderStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => OrderStatus.menunggu),
        metodeBayar: j['paymentMethod'],
      );
}
