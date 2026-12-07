import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/storage.dart';
import '../app_models.dart';

/// Error REST dengan status HTTP dan pesan dari server.
class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Klien REST untuk mode backend nyata ([ApiConfig.useMock] == false).
class ApiService {
  final http.Client _client;
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  String get _baseUrl => ApiConfig.baseUrl;

  static Map<String, String> get _headers {
    final token = AppStorage.token;
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static const Duration _timeout = Duration(seconds: 15);
  static final RegExp _objectId = RegExp(r'^[0-9a-fA-F]{24}$');

  /// MySQL mengirim boolean sebagai tinyint (0/1), JSON mock bisa bool.
  static bool _asBool(dynamic value, {bool fallback = true}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value.toString().toLowerCase();
    return text == 'true' || text == '1';
  }

  dynamic _decode(http.Response res, {int expected = 200}) {
    dynamic data;
    if (res.body.isNotEmpty) {
      try {
        data = jsonDecode(res.body);
      } catch (_) {
        data = null;
      }
    }
    if (res.statusCode == expected) return data;
    final message = (data is Map && data['message'] != null)
        ? data['message'].toString()
        : 'Permintaan gagal (${res.statusCode}).';
    throw ApiException(res.statusCode, message);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(0, 'Tidak bisa terhubung ke server.');
    }
  }

  Future<dynamic> _get(String path) async {
    final res = await _send(() => _client.get(Uri.parse('$_baseUrl$path'), headers: _headers));
    return _decode(res);
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body, {int expected = 200}) async {
    final res = await _send(
      () => _client.post(Uri.parse('$_baseUrl$path'), headers: _headers, body: jsonEncode(body)),
    );
    return _decode(res, expected: expected);
  }

  Future<dynamic> _put(String path, Map<String, dynamic> body) async {
    final res = await _send(
      () => _client.put(Uri.parse('$_baseUrl$path'), headers: _headers, body: jsonEncode(body)),
    );
    return _decode(res);
  }

  Future<dynamic> _delete(String path) async {
    final res = await _send(() => _client.delete(Uri.parse('$_baseUrl$path'), headers: _headers));
    return _decode(res);
  }

  // --- Baca ---
  Future<List<MenuItem>> fetchMenus({int limit = 500, int offset = 0}) async {
    final data = await _get('/menus?limit=$limit&offset=$offset');
    return (data as List).map((e) => _menuFromApi(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<List<AppUser>> fetchUsers({int limit = 500, int offset = 0}) async {
    final data = await _get('/users?limit=$limit&offset=$offset');
    return (data as List).map((e) => _userFromApi(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<List<Pesanan>> fetchOrders({int limit = 500, int offset = 0}) async {
    final data = await _get('/orders?limit=$limit&offset=$offset');
    return (data as List).map((e) => _orderFromApi(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<AppUser> fetchMe() async {
    final data = await _get('/me');
    return _userFromApi(Map<String, dynamic>.from(data as Map));
  }

  Future<Map<String, dynamic>> fetchSettings() async {
    final data = await _get('/settings');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> settings) async {
    final data = await _put('/settings', settings);
    return Map<String, dynamic>.from(data as Map);
  }

  // --- Tulis ---
  Future<Pesanan> createOrder({
    required List<CartItem> items,
    required String paymentMethod,
    String? buktiBayarUrl,
    String? voucherKode,
    bool usePoints = false,
  }) async {
    final data = await _post(
      '/orders',
      {
        'items': items.map((e) => {'menuId': e.menu.id, 'qty': e.qty}).toList(),
        'paymentMethod': paymentMethod,
        'buktiBayarUrl': buktiBayarUrl,
        'voucherKode': voucherKode,
        'usePoints': usePoints,
      },
      expected: 201,
    );
    return _orderFromApi(Map<String, dynamic>.from((data as Map)['order'] as Map));
  }

  Future<Pesanan> updateOrderStatus(String id, OrderStatus status) async {
    final data = await _put('/orders/$id/status', {'status': status.name});
    return _orderFromApi(Map<String, dynamic>.from((data as Map)['order'] as Map));
  }

  Future<void> register({
    required String nama,
    required String email,
    required String nim,
    required String password,
    String? kelas,
  }) async {
    await _post(
      '/register',
      {'nama': nama, 'email': email, 'nim': nim, 'password': password, 'kelas': kelas},
      expected: 201,
    );
  }

  Future<AppUser> createUser(AppUser u) async {
    final data = await _post(
      '/users',
      {
        'nama': u.nama,
        'email': u.email,
        'nim': u.identitas,
        'role': u.role.name,
        'kelas': u.kelas,
        'password': u.password,
      },
      expected: 201,
    );
    return _userFromApi(Map<String, dynamic>.from(data as Map));
  }

  Future<AppUser> updateUser(AppUser u) async {
    final data = await _put(
      '/users/${u.id}',
      {
        'nama': u.nama,
        'email': u.email,
        'nim': u.identitas,
        'role': u.role.name,
        'kelas': u.kelas,
        if (u.password.isNotEmpty) 'password': u.password,
      },
    );
    return _userFromApi(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteUser(String id) => _delete('/users/$id');

  Future<MenuItem> saveMenu(MenuItem m) async {
    final body = {
      'nama': m.nama,
      'kategori': m.kategori,
      'harga': m.harga,
      'deskripsi': m.deskripsi,
      'stok': m.stok,
      'tersedia': m.tersedia,
      'gambar': m.fotoUrl,
    };
    final isRemote = _objectId.hasMatch(m.id) || int.tryParse(m.id) != null;
    final dynamic data = isRemote
        ? await _put('/menus/${m.id}', body)
        : await _post('/menus', body, expected: 201);
    return _menuFromApi(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteMenu(String id) async {
    if (!_objectId.hasMatch(id) && int.tryParse(id) == null) return;
    await _delete('/menus/$id');
  }

  /// Upload gambar (base64 data URL). Mengembalikan URL absolut gambar.
  Future<String> uploadImage(String dataUrl) async {
    if (ApiConfig.useMock) return dataUrl;
    final data = await _post('/upload', {'data': dataUrl}, expected: 201);
    final url = (data as Map)['url'] as String? ?? '';
    if (url.startsWith('/')) {
      final uri = Uri.parse(_baseUrl);
      return '${uri.scheme}://${uri.authority}$url';
    }
    return url;
  }

  // --- Chat ---
  Future<List<ChatMessage>> fetchChats({int limit = 500, int offset = 0}) async {
    final data = await _get('/chats?limit=$limit&offset=$offset');
    return (data as List).map((e) => _chatFromApi(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<ChatMessage> createChat(ChatMessage c) async {
    final data = await _post(
      '/chats',
      {'pesananId': c.pesananId, 'text': c.text},
      expected: 201,
    );
    return _chatFromApi(Map<String, dynamic>.from(data as Map));
  }

  Future<void> markChatRead(String pesananId) async {
    await _put('/chats/read', {'pesananId': pesananId});
  }

  // --- Review ---
  Future<List<Review>> fetchReviews(String menuId) async {
    final data = await _get('/reviews/$menuId');
    return (data as List).map((e) => Review.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> createReview(Review r) async {
    await _post(
      '/reviews',
      {'menuId': r.menuId, 'rating': r.rating, 'comment': r.comment},
      expected: 201,
    );
  }

  // --- Voucher ---
  Future<List<Voucher>> fetchVouchers() async {
    final data = await _get('/vouchers');
    return (data as List).map((e) => Voucher.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<Voucher> saveVoucher(Voucher v) async {
    final body = {
      'kode': v.kode,
      'nama': v.nama,
      'diskonPersen': v.diskonPersen,
      'diskonNominal': v.diskonNominal,
      'minBelanja': v.minBelanja,
      'aktif': v.aktif,
      'berlakuHingga': v.berlakuHingga?.toIso8601String(),
    };
    final isRemote = int.tryParse(v.id) != null;
    final dynamic data = isRemote
        ? await _put('/vouchers/${v.id}', body)
        : await _post('/vouchers', body, expected: 201);
    return Voucher.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Map<String, dynamic>> applyVoucher(String kode, int total) async {
    final data = await _post('/vouchers/apply', {'kode': kode, 'total': total});
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> deleteVoucher(String id) async {
    if (int.tryParse(id) == null) return;
    await _delete('/vouchers/$id');
  }

  // --- Pemetaan JSON server -> model lokal ---
  MenuItem _menuFromApi(Map<String, dynamic> j) => MenuItem(
        id: (j['_id'] ?? j['id']).toString(),
        nama: j['nama'] ?? '',
        harga: (j['harga'] as num?)?.toInt() ?? 0,
        deskripsi: j['deskripsi'] ?? '',
        kategori: j['kategori'] ?? 'Makanan',
        tersedia: _asBool(j['tersedia']),
        fotoUrl: j['gambar'],
        stok: (j['stok'] as num?)?.toInt() ?? 0,
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        ratingCount: (j['ratingCount'] as num?)?.toInt() ?? 0,
      );

  AppUser _userFromApi(Map<String, dynamic> j) => AppUser(
        id: (j['_id'] ?? j['id']).toString(),
        nama: j['nama'] ?? '',
        email: j['email'] ?? '',
        password: '',
        role: UserRole.values.firstWhere((r) => r.name == j['role'], orElse: () => UserRole.customer),
        identitas: j['nim'] ?? '',
        kelas: j['kelas'],
        points: (j['points'] as num?)?.toInt() ?? 0,
      );

  Pesanan _orderFromApi(Map<String, dynamic> j) => Pesanan(
        id: (j['_id'] ?? j['id']).toString(),
        nomor: j['nomor'] ?? '',
        customerId: '',
        userId: (j['userId'] ?? '').toString(),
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
        buktiBayarUrl: j['buktiBayarUrl'],
        subtotal: (j['subtotal'] as num?)?.toInt() ?? 0,
        diskonVoucher: (j['diskonVoucher'] as num?)?.toInt() ?? 0,
        diskonPoin: (j['diskonPoin'] as num?)?.toInt() ?? 0,
        poinDipakai: (j['poinDipakai'] as num?)?.toInt() ?? 0,
        voucherKode: j['voucherKode'],
      );

  ChatMessage _chatFromApi(Map<String, dynamic> j) => ChatMessage(
        id: (j['id'] ?? j['_id']).toString(),
        pesananId: (j['pesananId'] ?? '').toString(),
        senderId: (j['senderId'] ?? '').toString(),
        senderNama: j['senderNama'] ?? '',
        senderRole: UserRole.values.firstWhere((r) => r.name == j['senderRole'], orElse: () => UserRole.customer),
        text: j['text'] ?? '',
        waktu: DateTime.tryParse(j['createdAt'] ?? '')?.toLocal() ?? DateTime.now(),
        readByReceiver: j['readByReceiver'] == 1 || j['readByReceiver'] == true,
      );
}
