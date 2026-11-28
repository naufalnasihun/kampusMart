import 'dart:async';
import 'dart:convert';
import 'app_models.dart';
import 'core/constants.dart';
import 'core/storage.dart';
import 'services/api_service.dart';

class AppStore {
  static final ApiService _api = ApiService();

  /// Kirim perubahan ke backend bila mode backend aktif (bukan mock).
  static void _sync(Future<void> Function() action) {
    if (ApiConfig.useMock) return;
    unawaited(action().catchError((_) {}));
  }

  /// Muat data dari backend saat aplikasi dibuka (mode backend nyata).
  static Future<void> syncFromApi() async {
    if (ApiConfig.useMock) return;
    try {
      final serverUsers = await _api.fetchUsers();
      if (serverUsers.isNotEmpty) {
        users
          ..clear()
          ..addAll(serverUsers);
      }
      final serverMenus = await _api.fetchMenus();
      if (serverMenus.isNotEmpty) {
        menus
          ..clear()
          ..addAll(serverMenus);
      }
      final serverOrders = await _api.fetchOrders();
      pesanans
        ..clear()
        ..addAll(serverOrders);
      final serverChats = await _api.fetchChats();
      chats
        ..clear()
        ..addAll(serverChats);
    } catch (_) {
      // Gagal sinkronisasi: pertahankan data lokal yang sudah ada.
    }
  }

  static final List<AppUser> users = [
    AppUser(id: 'u1', nama: 'Admin UNHASY', email: 'admin@unhasy.ac.id', password: 'admin123', role: UserRole.admin, identitas: 'ADM001'),
    AppUser(id: 'u2', nama: 'Kasir Kantin', email: 'kasir@unhasy.ac.id', password: 'kasir123', role: UserRole.kasir, identitas: 'KSR001'),
    AppUser(id: 'u3', nama: 'Budi Mahasiswa', email: '210701001', password: 'budi123', role: UserRole.customer, identitas: '210701001', kelas: 'TI-3A'),
    AppUser(id: 'u4', nama: 'Sari Wulandari', email: '210701015', password: 'sari123', role: UserRole.customer, identitas: '210701015', kelas: 'SI-2B'),
  ];
  static AppUser? currentUser;

  static final List<MenuItem> menus = [
    MenuItem(id: 'm1', nama: 'Ayam Geprek Sambal', harga: 18000, deskripsi: 'Ayam krispi + sambal bawang pedas', kategori: 'Makanan', tersedia: true),
    MenuItem(id: 'm2', nama: 'Nasi Goreng Special', harga: 20000, deskripsi: 'Telur, ayam suwir, kerupuk', kategori: 'Makanan', tersedia: true),
    MenuItem(id: 'm3', nama: 'Mie Ayam Bakso', harga: 16000, deskripsi: 'Mie kenyal + ayam + bakso sapi', kategori: 'Makanan', tersedia: false),
    MenuItem(id: 'm4', nama: 'Es Teh Manis', harga: 6000, deskripsi: 'Teh segar gula aren', kategori: 'Minuman', tersedia: true),
    MenuItem(id: 'm5', nama: 'Kopi Susu Gula Aren', harga: 14000, deskripsi: 'Espresso + susu + aren', kategori: 'Minuman', tersedia: true),
    MenuItem(id: 'm6', nama: 'Roti Bakar Coklat', harga: 12000, deskripsi: 'Roti panggang coklat keju', kategori: 'Snack', tersedia: true),
    MenuItem(id: 'm7', nama: 'Dimsum Ayam 4pcs', harga: 15000, deskripsi: 'Dimsum kukus saus mentai', kategori: 'Snack', tersedia: true),
    MenuItem(id: 'm8', nama: 'Air Mineral', harga: 4000, deskripsi: '600ml dingin', kategori: 'Minuman', tersedia: true),
  ];
  static List<CartItem> cart = [];

  static void addToCart(MenuItem item) {
    if (item.stok <= 0) return; // stok habis
    final idx = cart.indexWhere((i) => i.menu.id == item.id);
    if (idx != -1) {
      if (cart[idx].qty + 1 > item.stok) return; // tidak bisa tambah lebih dari stok
      cart[idx].qty++;
    } else {
      cart.add(CartItem(menu: item));
    }
    save();
  }

  static void removeFromCart(String menuId) {
    cart.removeWhere((i) => i.menu.id == menuId);
    save();
  }

  static void clearCart() {
    cart.clear();
    save();
  }

  static void reduceStock(List<CartItem> items) {
    for (final ci in items) {
      final mIndex = menus.indexWhere((mi) => mi.id == ci.menu.id);
      if (mIndex != -1) {
        final m = menus[mIndex];
        m.stok = (m.stok - ci.qty).clamp(0, 999999);
        m.tersedia = m.stok > 0;
      }
    }
    save();
  }

  static final List<Pesanan> pesanans = [
    Pesanan(id: 'p1', nomor: 'NU-24001', customerId: 'c1', userId: 'u3', customerNama: 'Budi Mahasiswa', nim: '210701001', username: 'budi@nongkrongin.test', kelas: 'TI-3A', waktu: DateTime.now().subtract(const Duration(hours: 2)), status: OrderStatus.menunggu, items: [OrderItem(menuId: 'm1', nama: 'Ayam Geprek Sambal', harga: 18000, qty: 1), OrderItem(menuId: 'm4', nama: 'Es Teh Manis', harga: 6000, qty: 2)]),
    Pesanan(id: 'p2', nomor: 'NU-24002', customerId: 'c2', userId: 'u4', customerNama: 'Sari Wulandari', nim: '210701015', username: 'sari@nongkrongin.test', kelas: 'SI-2B', waktu: DateTime.now().subtract(const Duration(hours: 5)), status: OrderStatus.diproses, items: [OrderItem(menuId: 'm2', nama: 'Nasi Goreng Special', harga: 20000, qty: 2)]),
    Pesanan(id: 'p3', nomor: 'NU-24003', customerId: 'c1', userId: 'u3', customerNama: 'Budi Mahasiswa', nim: '210701001', username: 'budi@nongkrongin.test', kelas: 'TI-3A', waktu: DateTime.now().subtract(const Duration(days: 1)), status: OrderStatus.selesai, items: [OrderItem(menuId: 'm5', nama: 'Kopi Susu Gula Aren', harga: 14000, qty: 1)]),
  ];
  static final List<ChatMessage> chats = [
    ChatMessage(id: 'c1', pesananId: 'p1', senderId: 'u2', senderNama: 'Kasir Kantin', senderRole: UserRole.kasir, text: 'Halo Budi, ayam geprek level pedasnya sedang atau extra?', waktu: DateTime.now().subtract(const Duration(hours: 1, minutes: 30))),
    ChatMessage(id: 'c2', pesananId: 'p1', senderId: 'u3', senderNama: 'Budi Mahasiswa', senderRole: UserRole.customer, text: 'Sedang aja kak, terima kasih 🙏', waktu: DateTime.now().subtract(const Duration(hours: 1, minutes: 15))),
    ChatMessage(id: 'c3', pesananId: 'p2', senderId: 'u2', senderNama: 'Kasir Kantin', senderRole: UserRole.kasir, text: 'Sari, pesananmu diproses ya, estimasi 8 menit.', waktu: DateTime.now().subtract(const Duration(hours: 4))),
  ];
  static String nextNomor() => 'NU-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
  static void addUser(AppUser u) { users.add(u); save(); _sync(() => _api.register(nama: u.nama, email: u.email, nim: u.identitas, password: u.password, role: u.role.name, kelas: u.kelas)); }
  static void updateUser(AppUser u){ final i=users.indexWhere((x)=>x.id==u.id); if(i!=-1) users[i]=u; save(); _sync(() => _api.updateUser(u)); }
  static void deleteUser(String id) { users.removeWhere((x)=>x.id==id); save(); _sync(() => _api.deleteUser(id)); }

  /// Reset password berdasarkan email/NIM (mode demo).
  static bool resetPasswordByEmail(String email, String newPassword) {
    final key = email.trim().toLowerCase();
    final i = users.indexWhere((u) => u.email.toLowerCase() == key || u.identitas.toLowerCase() == key);
    if (i == -1) return false;
    users[i].password = newPassword;
    save();
    return true;
  }
  static void addMenu(MenuItem m){ menus.add(m); save(); _sync(() => _api.saveMenu(m)); }
  static void updateMenu(MenuItem m){ final i=menus.indexWhere((x)=>x.id==m.id); if(i!=-1) menus[i]=m; save(); _sync(() => _api.saveMenu(m)); }
  static void deleteMenu(String id){ menus.removeWhere((x)=>x.id==id); save(); _sync(() => _api.deleteMenu(id)); }
  static List<ChatMessage> chatFor(String id)=> chats.where((c)=>c.pesananId==id).toList()..sort((a,b)=>a.waktu.compareTo(b.waktu));
  static int unreadFor(String pid,String myId)=> chats.where((c)=>c.pesananId==pid && c.senderId!=myId && !c.readByReceiver).length;
  static void sendChat({required String pesananId, required String text}){ final me=currentUser!; final msg=ChatMessage(id:'c${DateTime.now().millisecondsSinceEpoch}', pesananId:pesananId, senderId:me.id, senderNama:me.nama, senderRole:me.role, text:text.trim(), waktu:DateTime.now()); chats.add(msg); save(); _sync(() => _api.createChat(msg)); }
  static void markRead(String pid,String myId){ for(final c in chats){ if(c.pesananId==pid && c.senderId!=myId) c.readByReceiver=true; } save(); _sync(() => _api.markChatRead(pid, myId)); }
  static void updatePesananStatus(String pid, OrderStatus s) {
    final i = pesanans.indexWhere((x) => x.id == pid);
    if (i != -1) pesanans[i] = pesanans[i].copyWith(status: s);
    save();
    _sync(() => _api.updateOrderStatus(pid, s));
  }

  static void addPesanan(Pesanan p) { pesanans.add(p); save(); _sync(() => _api.createOrder(p)); }

  // --- Persistensi lokal (tanpa backend) ---
  static const _kUsers = 'store_users';
  static const _kMenus = 'store_menus';
  static const _kPesanan = 'store_pesanan';
  static const _kChats = 'store_chats';
  static const _kCart = 'store_cart';

  /// Muat data tersimpan. Panggil sekali setelah [AppStorage.init].
  static void load() {
    final usersRaw = AppStorage.getString(_kUsers);
    if (usersRaw != null) {
      try {
        final list = (jsonDecode(usersRaw) as List)
            .map((e) => AppUser.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (list.isNotEmpty) {
          users
            ..clear()
            ..addAll(list);
        }
      } catch (_) {}
    }

    final menusRaw = AppStorage.getString(_kMenus);
    if (menusRaw != null) {
      try {
        final list = (jsonDecode(menusRaw) as List)
            .map((e) => MenuItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (list.isNotEmpty) {
          menus
            ..clear()
            ..addAll(list);
        }
      } catch (_) {}
    }

    final pesananRaw = AppStorage.getString(_kPesanan);
    if (pesananRaw != null) {
      try {
        final list = (jsonDecode(pesananRaw) as List)
            .map((e) => Pesanan.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        pesanans
          ..clear()
          ..addAll(list);
      } catch (_) {}
    }

    final chatsRaw = AppStorage.getString(_kChats);
    if (chatsRaw != null) {
      try {
        final list = (jsonDecode(chatsRaw) as List)
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        chats
          ..clear()
          ..addAll(list);
      } catch (_) {}
    }

    final cartRaw = AppStorage.getString(_kCart);
    if (cartRaw != null) {
      try {
        final list = <CartItem>[];
        for (final e in jsonDecode(cartRaw) as List) {
          final m = Map<String, dynamic>.from(e as Map);
          final menuId = m['menuId']?.toString();
          MenuItem? menu;
          for (final x in menus) {
            if (x.id == menuId) {
              menu = x;
              break;
            }
          }
          if (menu != null) {
            list.add(CartItem(menu: menu, qty: (m['qty'] as num?)?.toInt() ?? 1));
          }
        }
        cart = list;
      } catch (_) {}
    }
  }

  /// Simpan seluruh state ke penyimpanan lokal.
  static void save() {
    try {
      AppStorage.setString(_kUsers, jsonEncode(users.map((e) => e.toJson()).toList()));
      AppStorage.setString(_kMenus, jsonEncode(menus.map((e) => e.toJson()).toList()));
      AppStorage.setString(_kPesanan, jsonEncode(pesanans.map((e) => e.toJson()).toList()));
      AppStorage.setString(_kChats, jsonEncode(chats.map((e) => e.toJson()).toList()));
      AppStorage.setString(_kCart, jsonEncode(cart.map((e) => {'menuId': e.menu.id, 'qty': e.qty}).toList()));
    } catch (_) {}
  }
}
