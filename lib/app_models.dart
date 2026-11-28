// Nongkrongin Univ — models
enum UserRole { admin, kasir, customer }
enum OrderStatus { menunggu, diproses, siapDiambil, selesai }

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
    case OrderStatus.diproses: return 'Diproses';
    case OrderStatus.siapDiambil: return 'Siap Diambil';
    case OrderStatus.selesai: return 'Selesai';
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
  AppUser({required this.id, required this.nama, required this.email, required this.password, required this.role, required this.identitas, this.kelas});

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'email': email,
        'password': password,
        'role': role.name,
        'identitas': identitas,
        'kelas': kelas,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'].toString(),
        nama: j['nama'] ?? '',
        email: j['email'] ?? '',
        password: j['password'] ?? '',
        role: UserRole.values.firstWhere((r) => r.name == j['role'], orElse: () => UserRole.customer),
        identitas: j['identitas'] ?? '',
        kelas: j['kelas'],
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
  MenuItem({required this.id, required this.nama, required this.harga, required this.deskripsi, required this.kategori, this.tersedia = true, this.fotoUrl, this.stok = 10});

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'harga': harga,
        'deskripsi': deskripsi,
        'kategori': kategori,
        'tersedia': tersedia,
        'fotoUrl': fotoUrl,
        'stok': stok,
      };

  factory MenuItem.fromJson(Map<String, dynamic> j) => MenuItem(
        id: j['id'].toString(),
        nama: j['nama'] ?? '',
        harga: (j['harga'] as num?)?.toInt() ?? 0,
        deskripsi: j['deskripsi'] ?? '',
        kategori: j['kategori'] ?? 'Makanan',
        tersedia: j['tersedia'] ?? true,
        fotoUrl: j['fotoUrl'],
        stok: (j['stok'] as num?)?.toInt() ?? 0,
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
  Pesanan({required this.id, required this.nomor, required this.customerId, required this.userId, required this.customerNama, required this.nim, required this.username, this.kelas, required this.waktu, required this.items, this.status = OrderStatus.menunggu, this.buktiBayarUrl, this.metodeBayar});
  int get total => items.fold(0, (a,b)=>a+b.subtotal);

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
        waktu: DateTime.tryParse(j['waktu'] ?? '') ?? DateTime.now(),
        readByReceiver: j['readByReceiver'] ?? false,
      );
}
