// Nongkrongin Univ — models
enum UserRole { admin, kasir, customer }
enum OrderStatus { menunggu, verifikasi, diproses, siapDiambil, selesai, dibatalkan }

String roleLabel(UserRole r) {
  switch (r) {
    case UserRole.admin: return 'Admin';
    case UserRole.kasir: return 'Kasir';
    case UserRole.customer: return 'Customer';
  }
}
String statusLabel(OrderStatus s) {
  switch (s) {
    case OrderStatus.menunggu: return 'Menunggu';
    case OrderStatus.verifikasi: return 'Verifikasi Bayar';
    case OrderStatus.diproses: return 'Diproses';
    case OrderStatus.siapDiambil: return 'Siap Diambil';
    case OrderStatus.selesai: return 'Selesai';
    case OrderStatus.dibatalkan: return 'Dibatalkan';
  }
}

class AppUser {
  final String id;
  String nama;
  String email; // username = email (login)
  String password;
  UserRole role;
  String identitas; // ID admin/kasir atau NIM fallback
  String? kelas;
  int points; // poin loyalti customer
  AppUser({required this.id, required this.nama, required this.email, required this.password, required this.role, required this.identitas, this.kelas, this.points = 0});

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'email': email,
        'password': password,
        'role': role.name,
        'identitas': identitas,
        'kelas': kelas,
        'points': points,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'].toString(),
        nama: j['nama'] ?? '',
        email: j['email'] ?? '',
        password: j['password'] ?? '',
        role: UserRole.values.firstWhere((r) => r.name == j['role'], orElse: () => UserRole.customer),
        identitas: j['identitas'] ?? '',
        kelas: j['kelas'],
        points: (j['points'] as num?)?.toInt() ?? 0,
      );
}

class MenuItem {
  final String id;
  String nama;
  int harga;
  String deskripsi;
  String kategori;
  bool tersedia;
  String? fotoUrl;
  int stok;
  double rating; // rata-rata rating
  int ratingCount; // jumlah ulasan
  MenuItem({required this.id, required this.nama, required this.harga, required this.deskripsi, required this.kategori, this.tersedia = true, this.fotoUrl, this.stok = 10, this.rating = 0, this.ratingCount = 0});

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'harga': harga,
        'deskripsi': deskripsi,
        'kategori': kategori,
        'tersedia': tersedia,
        'fotoUrl': fotoUrl,
        'stok': stok,
        'rating': rating,
        'ratingCount': ratingCount,
      };

  factory MenuItem.fromJson(Map<String, dynamic> j) => MenuItem(
        id: j['id'].toString(),
        nama: j['nama'] ?? '',
        harga: (j['harga'] as num?)?.toInt() ?? 0,
        deskripsi: j['deskripsi'] ?? '',
        kategori: j['kategori'] ?? 'Makanan',
        tersedia: j['tersedia'] == null
            ? true
            : (j['tersedia'] is bool ? j['tersedia'] as bool : j['tersedia'].toString() == '1' || j['tersedia'].toString() == 'true'),
        fotoUrl: j['fotoUrl'],
        stok: (j['stok'] as num?)?.toInt() ?? 0,
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        ratingCount: (j['ratingCount'] as num?)?.toInt() ?? 0,
      );
}
class CartItem {
  final MenuItem menu;
  int qty;
  CartItem({required this.menu, this.qty = 1});
  int get subtotal => menu.harga * qty;
}
class OrderItem {
  final String menuId; final String nama; final int harga; int qty;
  OrderItem({required this.menuId, required this.nama, required this.harga, required this.qty});
  int get subtotal => harga * qty;

  Map<String, dynamic> toJson() => {'menuId': menuId, 'nama': nama, 'harga': harga, 'qty': qty};

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        menuId: j['menuId']?.toString() ?? '',
        nama: j['nama'] ?? '',
        harga: (j['harga'] as num?)?.toInt() ?? 0,
        qty: (j['qty'] as num?)?.toInt() ?? 0,
      );
}

class Pesanan {
  final String id;
  final String nomor;
  final String customerId; // customers.id
  final String userId; // users.id — relasi
  // snapshot identitas saat pesan (jangan query ulang jika customer dihapus)
  final String customerNama;
  final String nim;
  final String username; // email
  final String? kelas;
  final DateTime waktu;
  final List<OrderItem> items;
  OrderStatus status;
  String? buktiBayarUrl;
  String? metodeBayar;
  final int subtotal;
  final int diskonVoucher;
  final int diskonPoin;
  final int poinDipakai;
  final String? voucherKode;
  Pesanan({
    required this.id,
    required this.nomor,
    required this.customerId,
    required this.userId,
    required this.customerNama,
    required this.nim,
    required this.username,
    this.kelas,
    required this.waktu,
    required this.items,
    this.status = OrderStatus.menunggu,
    this.buktiBayarUrl,
    this.metodeBayar,
    this.subtotal = 0,
    this.diskonVoucher = 0,
    this.diskonPoin = 0,
    this.poinDipakai = 0,
    this.voucherKode,
  });

  int get subtotalHarga => subtotal > 0 ? subtotal : items.fold(0, (a, b) => a + b.subtotal);
  int get total => (subtotalHarga - diskonVoucher - diskonPoin).clamp(0, 1 << 31);

  Pesanan copyWith({OrderStatus? status, String? buktiBayarUrl, String? metodeBayar}) {
    return Pesanan(
      id: id,
      nomor: nomor,
      customerId: customerId,
      userId: userId,
      customerNama: customerNama,
      nim: nim,
      username: username,
      kelas: kelas,
      waktu: waktu,
      items: items,
      status: status ?? this.status,
      buktiBayarUrl: buktiBayarUrl ?? this.buktiBayarUrl,
      metodeBayar: metodeBayar ?? this.metodeBayar,
      subtotal: subtotal,
      diskonVoucher: diskonVoucher,
      diskonPoin: diskonPoin,
      poinDipakai: poinDipakai,
      voucherKode: voucherKode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nomor': nomor,
        'customerId': customerId,
        'userId': userId,
        'customerNama': customerNama,
        'nim': nim,
        'username': username,
        'kelas': kelas,
        'waktu': waktu.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'status': status.name,
        'buktiBayarUrl': buktiBayarUrl,
        'metodeBayar': metodeBayar,
        'subtotal': subtotal,
        'diskonVoucher': diskonVoucher,
        'diskonPoin': diskonPoin,
        'poinDipakai': poinDipakai,
        'voucherKode': voucherKode,
      };

  factory Pesanan.fromJson(Map<String, dynamic> j) => Pesanan(
        id: j['id'].toString(),
        nomor: j['nomor'] ?? '',
        customerId: j['customerId'] ?? '',
        userId: j['userId'] ?? '',
        customerNama: j['customerNama'] ?? '',
        nim: j['nim'] ?? '',
        username: j['username'] ?? '',
        kelas: j['kelas'],
        waktu: DateTime.tryParse(j['waktu'] ?? '') ?? DateTime.now(),
        items: ((j['items'] as List?) ?? const [])
            .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        status: OrderStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => OrderStatus.menunggu),
        buktiBayarUrl: j['buktiBayarUrl'],
        metodeBayar: j['metodeBayar'],
        subtotal: (j['subtotal'] as num?)?.toInt() ?? 0,
        diskonVoucher: (j['diskonVoucher'] as num?)?.toInt() ?? 0,
        diskonPoin: (j['diskonPoin'] as num?)?.toInt() ?? 0,
        poinDipakai: (j['poinDipakai'] as num?)?.toInt() ?? 0,
        voucherKode: j['voucherKode'],
      );
}

class ChatMessage {
  final String id; final String pesananId; final String senderId; final String senderNama; final UserRole senderRole; final String text; final DateTime waktu; bool readByReceiver;
  ChatMessage({required this.id, required this.pesananId, required this.senderId, required this.senderNama, required this.senderRole, required this.text, required this.waktu, this.readByReceiver=false});

  Map<String, dynamic> toJson() => {
        'id': id,
        'pesananId': pesananId,
        'senderId': senderId,
        'senderNama': senderNama,
        'senderRole': senderRole.name,
        'text': text,
        'waktu': waktu.toIso8601String(),
        'readByReceiver': readByReceiver,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'].toString(),
        pesananId: j['pesananId'] ?? '',
        senderId: j['senderId'] ?? '',
        senderNama: j['senderNama'] ?? '',
        senderRole: UserRole.values.firstWhere((r) => r.name == j['senderRole'], orElse: () => UserRole.customer),
        text: j['text'] ?? '',
        waktu: DateTime.tryParse((j['waktu'] ?? j['createdAt'] ?? '').toString())?.toLocal() ?? DateTime.now(),
        readByReceiver: j['readByReceiver'] == true || j['readByReceiver'] == 1 || j['readByReceiver'] == '1',
      );
}

/// Ulasan & rating menu dari customer.
class Review {
  final String id;
  final String menuId;
  final String userId;
  final String userName;
  final int rating; // 1-5
  final String comment;
  final DateTime waktu;
  Review({required this.id, required this.menuId, required this.userId, required this.userName, required this.rating, required this.comment, required this.waktu});

  Map<String, dynamic> toJson() => {
        'id': id,
        'menuId': menuId,
        'userId': userId,
        'userName': userName,
        'rating': rating,
        'comment': comment,
        'waktu': waktu.toIso8601String(),
      };

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id: j['id'].toString(),
        menuId: j['menuId'] ?? '',
        userId: j['userId'] ?? '',
        userName: j['userName'] ?? '',
        rating: (j['rating'] as num?)?.toInt() ?? 5,
        comment: j['comment'] ?? '',
        waktu: DateTime.tryParse((j['waktu'] ?? j['createdAt'] ?? '').toString())?.toLocal() ?? DateTime.now(),
      );
}

/// Voucher diskon yang bisa dibuat admin & dipakai customer di checkout.
class Voucher {
  final String id;
  final String kode;
  final String nama;
  final int diskonPersen; // 0-100
  final int? diskonNominal; // diskon tetap (opsional, salah satu)
  final int minBelanja; // minimal total untuk bisa dipakai
  final bool aktif;
  final DateTime? berlakuHingga;
  Voucher({required this.id, required this.kode, required this.nama, this.diskonPersen = 0, this.diskonNominal, this.minBelanja = 0, this.aktif = true, this.berlakuHingga});

  Map<String, dynamic> toJson() => {
        'id': id,
        'kode': kode,
        'nama': nama,
        'diskonPersen': diskonPersen,
        'diskonNominal': diskonNominal,
        'minBelanja': minBelanja,
        'aktif': aktif,
        'berlakuHingga': berlakuHingga?.toIso8601String(),
      };

  factory Voucher.fromJson(Map<String, dynamic> j) => Voucher(
        id: j['id'].toString(),
        kode: j['kode'] ?? '',
        nama: j['nama'] ?? '',
        diskonPersen: (j['diskonPersen'] as num?)?.toInt() ?? 0,
        diskonNominal: (j['diskonNominal'] as num?)?.toInt(),
        minBelanja: (j['minBelanja'] as num?)?.toInt() ?? 0,
        aktif: j['aktif'] == null
            ? true
            : (j['aktif'] is bool ? j['aktif'] as bool : j['aktif'].toString() == '1' || j['aktif'].toString() == 'true'),
        berlakuHingga: j['berlakuHingga'] != null ? DateTime.tryParse(j['berlakuHingga']) : null,
      );

  /// Hitung potongan untuk total belanja tertentu.
  int hitungDiskon(int total) {
    if (total < minBelanja) return 0;
    if (diskonNominal != null && diskonNominal! > 0) {
      return diskonNominal!.clamp(0, total);
    }
    if (diskonPersen > 0) {
      return (total * diskonPersen ~/ 100).clamp(0, total);
    }
    return 0;
  }
}
