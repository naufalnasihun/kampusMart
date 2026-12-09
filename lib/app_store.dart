import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import 'app_models.dart';
import 'core/constants.dart';
import 'core/storage.dart';
import 'services/api_service.dart';
import 'services/local_notification_service.dart';

class AppStore {
  static final ApiService _api = ApiService();

  /// Kontrol navigasi tab pada CustomerShell (index 3 = Keranjang).
  /// Dipakai snackbar "ditambahkan ke keranjang" untuk lompat langsung ke Keranjang.
  static final ValueNotifier<int> customerTab = ValueNotifier(0);

  /// Versi chat — bertambah setiap kali daftar chat berubah, untuk rebuild UI.
  static final ValueNotifier<int> chatVersion = ValueNotifier(0);
  static void _bumpChat() => chatVersion.value++;

  /// Versi daftar pesanan — bertambah saat daftar berubah (mis. pesanan baru
  /// dari customer lewat Socket.IO), agar halaman kasir rebuild tanpa reload.
  static final ValueNotifier<int> orderVersion = ValueNotifier(0);

  /// Tarik ulang daftar pesanan dari backend. Dipakai saat pesanan baru tiba
  /// lewat socket agar kasir langsung melihatnya tanpa refresh manual.
  static Future<void> _resyncOrders() async {
    if (ApiConfig.useMock) return;
    try {
      final serverOrders = await _api.fetchOrders();
      pesanans
        ..clear()
        ..addAll(serverOrders);
      save();
      orderVersion.value++;
    } catch (_) {
      // Gagal menyegarkan tidak boleh mengganggu alur lain.
    }
  }

  /// Muat semua data dari backend secara paralel. Error dipropagasikan agar
  /// pemanggil (splash/login) bisa membedakan sesi kedaluwarsa vs gangguan jaringan.
  static Future<void> syncFromApi() async {
    if (ApiConfig.useMock) return;
    final futures = <Future<void>>[
      _api.fetchMenus().then((serverMenus) {
        if (serverMenus.isNotEmpty) {
          menus
            ..clear()
            ..addAll(serverMenus);
        }
      }),
      _api.fetchOrders().then((serverOrders) {
        pesanans
          ..clear()
          ..addAll(serverOrders);
      }),
      _api.fetchChats().then((serverChats) {
        chats
          ..clear()
          ..addAll(serverChats);
      }),
      _api.fetchVouchers().then((v) {
        vouchers
          ..clear()
          ..addAll(v);
      }),
      _api.fetchSettings().then(_applySettings),
      _api.fetchMe().then((me) {
        currentUser = me;
        final i = users.indexWhere((u) => u.id == me.id);
        if (i != -1) {
          users[i] = me;
        } else {
          users.add(me);
        }
      }),
    ];
    if (currentUser?.role == UserRole.admin) {
      futures.add(_api.fetchUsers().then((serverUsers) {
        if (serverUsers.isNotEmpty) {
          users
            ..clear()
            ..addAll(serverUsers);
        }
      }));
    }
    await Future.wait(futures);
    save();
    connectSocket();
  }

  /// Segarkan data yang berubah setelah transaksi. Kegagalan tidak membatalkan
  /// pesanan yang sudah sukses di server.
  static Future<void> _refreshAfterMutation() async {
    if (ApiConfig.useMock) return;
    try {
      final results = await Future.wait<dynamic>([
        _api.fetchMenus(),
        _api.fetchOrders(),
        _api.fetchMe(),
      ]);
      final serverMenus = results[0] as List<MenuItem>;
      final serverOrders = results[1] as List<Pesanan>;
      final me = results[2] as AppUser;
      if (serverMenus.isNotEmpty) {
        menus
          ..clear()
          ..addAll(serverMenus);
      }
      pesanans
        ..clear()
        ..addAll(serverOrders);
      currentUser = me;
      final i = users.indexWhere((u) => u.id == me.id);
      if (i != -1) {
        users[i] = me;
      } else {
        users.add(me);
      }
      save();
    } catch (_) {
      // Data lokal tetap dipakai; server sudah menyimpan perubahan.
    }
  }

  static void _applySettings(Map<String, dynamic> settings) {
    if (settings['tokoBuka'] is bool) tokoBuka = settings['tokoBuka'] as bool;
    if (settings['jamBuka'] != null) jamBuka = settings['jamBuka'].toString();
    if (settings['jamTutup'] != null) jamTutup = settings['jamTutup'].toString();
    if (settings['namaKantin'] != null) namaKantin = settings['namaKantin'].toString();
    if (settings['alamatKantin'] != null) alamatKantin = settings['alamatKantin'].toString();
    if (settings['deskripsiKantin'] != null) deskripsiKantin = settings['deskripsiKantin'].toString();
    if (settings['tampilMenuHabis'] is bool) tampilMenuHabis = settings['tampilMenuHabis'] as bool;
  }

  // --- WebSocket (real-time order update) ---
  static socket_io.Socket? _socket;

  /// Hubungkan ke server Socket.IO. Token dikirim saat handshake; server
  /// menentukan room user/staff dari token, bukan dari data yang bisa dipalsukan.
  static void connectSocket() {
    if (ApiConfig.useMock) return;
    if (currentUser == null || AppStorage.token == null) return;
    if (_socket != null && _socket!.connected) return;
    try {
      _socket = socket_io.io(ApiConfig.socketUrl, <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': true,
        'auth': {'token': AppStorage.token},
      });
      _socket!.onConnect((_) {
        // Server otomatis join room berdasarkan token. Join ulang pesanan
        // dilakukan saat halaman chat dibuka.
      });
      _socket!.on('order:update', (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final id = (map['id'] ?? map['_id'])?.toString();
        if (id == null) return;
        final i = pesanans.indexWhere((p) => p.id == id);
        if (i == -1) {
          // Pesanan baru dari customer: beri tahu kasir lalu tarik ulang daftar
          // agar pesanan langsung muncul tanpa perlu refresh manual.
          final staff = currentUser?.role == UserRole.admin ||
              currentUser?.role == UserRole.kasir;
          if (staff && currentUser != null) {
            addNotification(
              userId: currentUser!.id,
              title: 'Pesanan baru ${map['nomor'] ?? ''}'.trim(),
              body: '${map['customerNama'] ?? 'Customer'} · menunggu diproses.',
            );
          }
          unawaited(_resyncOrders());
          return;
        }
        final newStatus = OrderStatus.values.firstWhere(
          (s) => s.name == map['status'],
          orElse: () => OrderStatus.menunggu,
        );
        final oldStatus = pesanans[i].status;
        pesanans[i] = pesanans[i].copyWith(status: newStatus);
        if (oldStatus != newStatus) {
          addNotification(
            userId: map['userId']?.toString() ?? pesanans[i].userId,
            title: 'Pesanan ${map['nomor'] ?? pesanans[i].nomor}',
            body: 'Status berubah menjadi ${statusLabel(newStatus)}',
          );
        }
        save();
        orderVersion.value++;
      });
      _socket!.on('chat:new', (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final msg = ChatMessage.fromJson(map);
        if (!chats.any((c) => c.id == msg.id)) {
          chats.add(msg);
          save();
          _bumpChat();
        }
      });
      _socket!.on('chat:read', (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final pid = map['pesananId']?.toString();
        final senderId = map['senderId']?.toString();
        if (pid != null) {
          for (final c in chats) {
            if (c.pesananId == pid && c.senderId != senderId) c.readByReceiver = true;
          }
          save();
          _bumpChat();
        }
      });
    } catch (_) {}
  }

  static void disconnectSocket() {
    _socket?.disconnect();
    _socket = null;
  }

  /// Gabung ke room pesanan tertentu untuk menerima chat real-time per pesanan.
  static void joinOrderRoom(String pesananId) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit('join-order', pesananId);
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
    MenuItem(id: 'm1', nama: 'Ayam Geprek Sambal', harga: 18000, deskripsi: 'Ayam krispi + sambal bawang pedas', kategori: 'Makanan', tersedia: true, stok: 100, fotoUrl: 'assets/menu/ayam-geprek.jpg'),
    MenuItem(id: 'm2', nama: 'Nasi Goreng Special', harga: 20000, deskripsi: 'Telur, ayam suwir, kerupuk', kategori: 'Makanan', tersedia: true, stok: 100, fotoUrl: 'assets/menu/nasi-goreng.jpg'),
    MenuItem(id: 'm3', nama: 'Mie Ayam Bakso', harga: 16000, deskripsi: 'Mie kenyal + ayam + bakso sapi', kategori: 'Makanan', tersedia: false, stok: 0, fotoUrl: 'assets/menu/mie-ayam-bakso.jpg'),
    MenuItem(id: 'm4', nama: 'Es Teh Manis', harga: 6000, deskripsi: 'Teh segar gula aren', kategori: 'Minuman', tersedia: true, stok: 100, fotoUrl: 'assets/menu/es-teh-manis.jpg'),
    MenuItem(id: 'm5', nama: 'Kopi Susu Gula Aren', harga: 14000, deskripsi: 'Espresso + susu + aren', kategori: 'Minuman', tersedia: true, stok: 100, fotoUrl: 'assets/menu/kopi-susu-aren.jpg'),
    MenuItem(id: 'm6', nama: 'Roti Bakar Coklat', harga: 12000, deskripsi: 'Roti panggang coklat keju', kategori: 'Snack', tersedia: true, stok: 100, fotoUrl: 'assets/menu/roti-bakar.jpg'),
    MenuItem(id: 'm7', nama: 'Dimsum Ayam 4pcs', harga: 15000, deskripsi: 'Dimsum kukus saus mentai', kategori: 'Snack', tersedia: true, stok: 100, fotoUrl: 'assets/menu/dimsum.jpg'),
    MenuItem(id: 'm8', nama: 'Air Mineral', harga: 4000, deskripsi: '600ml dingin', kategori: 'Minuman', tersedia: true, stok: 100, fotoUrl: 'assets/menu/air-mineral.png'),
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

  /// Kurangi stok secara lokal (mode mock / feedback UI).
  /// Pada mode API, pengurangan stok dilakukan atomik oleh server.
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
  static String jamBuka = '06:00';
  static String jamTutup = '22:00';
  static bool tokoBuka = true;
  static String namaKantin = 'Nongkrongin Univ';
  static String alamatKantin = 'Jl. Adisucipto No. 1, Kampus UNHASY';
  static String deskripsiKantin = 'Kantin kampus yang menyediakan makanan dan minuman segar untuk mahasiswa.';
  static bool tampilMenuHabis = false;

  // --- Operasional Toko ---
  static void setTokoBuka(bool buka) {
    tokoBuka = buka;
    save();
  }

  static void setJamOperasional(String buka, String tutup) {
    jamBuka = buka;
    jamTutup = tutup;
    save();
  }

  static void setInfoKantin({required String nama, required String alamat, required String deskripsi}) {
    namaKantin = nama;
    alamatKantin = alamat;
    deskripsiKantin = deskripsi;
    save();
  }

  static void setTampilMenuHabis(bool v) {
    tampilMenuHabis = v;
    save();
  }

  /// Kirim pengaturan toko ke server. Error dipropagasikan ke halaman admin.
  static Future<void> saveSettingsToApi() async {
    if (ApiConfig.useMock) {
      save();
      return;
    }
    final settings = await _api.updateSettings({
      'tokoBuka': tokoBuka,
      'jamBuka': jamBuka,
      'jamTutup': jamTutup,
      'namaKantin': namaKantin,
      'alamatKantin': alamatKantin,
      'deskripsiKantin': deskripsiKantin,
      'tampilMenuHabis': tampilMenuHabis,
    });
    _applySettings(settings);
    save();
  }

  // --- Review & Rating ---
  static final List<Review> reviews = [];

  static List<Review> reviewsFor(String menuId) =>
      reviews.where((r) => r.menuId == menuId).toList()..sort((a, b) => b.waktu.compareTo(a.waktu));

  static Future<void> addReview(Review r) async {
    if (!ApiConfig.useMock) await _api.createReview(r);
    reviews.add(r);
    // Update rating rata-rata menu secara lokal.
    final i = menus.indexWhere((m) => m.id == r.menuId);
    if (i != -1) {
      final m = menus[i];
      final all = reviewsFor(m.id);
      final avg = all.isEmpty ? 0.0 : all.map((e) => e.rating).reduce((a, b) => a + b) / all.length;
      m.rating = avg;
      m.ratingCount = all.length;
    }
    save();
  }

  // --- Voucher ---
  static final List<Voucher> vouchers = [];

  static Voucher? voucherByKode(String kode) {
    try {
      return vouchers.firstWhere((v) => v.kode.toLowerCase() == kode.trim().toLowerCase());
    } catch (_) {
      return null;
    }
  }

  /// Simpan voucher baru / perubahan voucher lewat satu jalur (POST/PUT).
  static Future<Voucher> saveVoucher(Voucher v) async {
    if (!ApiConfig.useMock) {
      final saved = await _api.saveVoucher(v);
      final i = vouchers.indexWhere((x) => x.id == saved.id || x.kode == saved.kode);
      if (i != -1) {
        vouchers[i] = saved;
      } else {
        vouchers.add(saved);
      }
      save();
      return saved;
    }
    final i = vouchers.indexWhere((x) => x.id == v.id);
    if (i != -1) {
      vouchers[i] = v;
    } else {
      vouchers.add(v);
    }
    save();
    return v;
  }

  static Future<void> addVoucher(Voucher v) async {
    await saveVoucher(v);
  }

  static Future<void> deleteVoucher(String id) async {
    if (!ApiConfig.useMock) await _api.deleteVoucher(id);
    vouchers.removeWhere((v) => v.id == id);
    save();
  }

  /// Hitung diskon untuk voucher tertentu di total belanja.
  /// Mengembalikan 0 jika voucher tidak valid/habis masa berlaku.
  static int diskonVoucher(Voucher? v, int total) {
    if (v == null) return 0;
    if (!v.aktif) return 0;
    if (v.berlakuHingga != null && v.berlakuHingga!.isBefore(DateTime.now())) return 0;
    return v.hitungDiskon(total);
  }

  /// Validasi voucher ke server (mode API) atau lokal (mode mock).
  /// Mengembalikan nominal diskon. Melempar error berisi alasan jika tidak valid.
  static Future<int> validateVoucher(String kode, int subtotal) async {
    if (!ApiConfig.useMock) {
      final data = await _api.applyVoucher(kode, subtotal);
      return (data['diskon'] as num?)?.toInt() ?? 0;
    }
    final v = voucherByKode(kode);
    if (v == null) throw Exception('Kode voucher tidak ditemukan.');
    if (!v.aktif) throw Exception('Voucher tidak aktif.');
    if (v.berlakuHingga != null && v.berlakuHingga!.isBefore(DateTime.now())) {
      throw Exception('Voucher sudah kedaluwarsa.');
    }
    if (subtotal < v.minBelanja) {
      throw Exception('Minimal belanja Rp${v.minBelanja}.');
    }
    final diskon = v.hitungDiskon(subtotal);
    if (diskon <= 0) throw Exception('Voucher tidak berlaku untuk belanja ini.');
    return diskon;
  }

  // --- Favorit (wishlist) per user ---
  static final Map<String, Set<String>> _favorites = {};

  static bool isFavorite(String userId, String menuId) =>
      _favorites[userId]?.contains(menuId) ?? false;

  static void toggleFavorite(String userId, String menuId) {
    final set = _favorites.putIfAbsent(userId, () => <String>{});
    if (set.contains(menuId)) {
      set.remove(menuId);
    } else {
      set.add(menuId);
    }
    save();
  }

  static List<MenuItem> favoritesFor(String userId) {
    final set = _favorites[userId] ?? <String>{};
    return menus.where((m) => set.contains(m.id)).toList();
  }

  // --- Poin Loyalti (khusus mode mock; mode API dihitung server) ---
  static void addPoints(String userId, int amount) {
    final i = users.indexWhere((u) => u.id == userId);
    if (i != -1) {
      users[i].points += amount;
      if (currentUser?.id == userId) currentUser = users[i];
      save();
    }
  }

  static int redeemPoints(String userId, int pointsToUse) {
    // 100 poin = Rp1.000 diskon. Mengembalikan nominal diskon.
    final i = users.indexWhere((u) => u.id == userId);
    if (i == -1) return 0;
    final used = pointsToUse.clamp(0, users[i].points);
    users[i].points -= used;
    if (currentUser?.id == userId) currentUser = users[i];
    save();
    return used * 10; // 100 poin -> Rp1.000
  }

  static Future<void> addUser(AppUser u) async {
    if (!ApiConfig.useMock) {
      final saved = await _api.createUser(u);
      users.add(saved);
    } else {
      users.add(u);
    }
    save();
  }

  static Future<void> updateUser(AppUser u) async {
    if (!ApiConfig.useMock) {
      final saved = await _api.updateUser(u);
      final i = users.indexWhere((x) => x.id == saved.id);
      if (i != -1) users[i] = saved;
      if (currentUser?.id == saved.id) currentUser = saved;
    } else {
      final i = users.indexWhere((x) => x.id == u.id);
      if (i != -1) users[i] = u;
      if (currentUser?.id == u.id) currentUser = u;
    }
    save();
  }

  static Future<void> deleteUser(String id) async {
    if (!ApiConfig.useMock) await _api.deleteUser(id);
    users.removeWhere((x) => x.id == id);
    if (currentUser?.id == id) currentUser = null;
    save();
  }

  /// Reset password berdasarkan email/NIM (mode demo).
  static bool resetPasswordByEmail(String email, String newPassword) {
    final key = email.trim().toLowerCase();
    final i = users.indexWhere((u) => u.email.toLowerCase() == key || u.identitas.toLowerCase() == key);
    if (i == -1) return false;
    users[i].password = newPassword;
    save();
    return true;
  }

  static Future<void> addMenu(MenuItem m) async {
    if (!ApiConfig.useMock) {
      final saved = await _api.saveMenu(m);
      menus.add(saved);
    } else {
      menus.add(m);
    }
    save();
  }

  static Future<void> updateMenu(MenuItem m) async {
    if (!ApiConfig.useMock) {
      final saved = await _api.saveMenu(m);
      final i = menus.indexWhere((x) => x.id == saved.id || x.id == m.id);
      if (i != -1) menus[i] = saved;
    } else {
      final i = menus.indexWhere((x) => x.id == m.id);
      if (i != -1) menus[i] = m;
    }
    save();
  }

  static Future<void> deleteMenu(String id) async {
    if (!ApiConfig.useMock) await _api.deleteMenu(id);
    menus.removeWhere((x) => x.id == id);
    save();
  }

  /// Upload gambar menu ke server. Pada mode mock mengembalikan data URL apa adanya.
  static Future<String> uploadMenuImage(String dataUrl) => _api.uploadImage(dataUrl);

  static List<ChatMessage> chatFor(String id) =>
      chats.where((c) => c.pesananId == id).toList()..sort((a, b) => a.waktu.compareTo(b.waktu));

  static int unreadFor(String pid, String myId) =>
      chats.where((c) => c.pesananId == pid && c.senderId != myId && !c.readByReceiver).length;

  static Future<void> sendChat({required String pesananId, required String text}) async {
    final me = currentUser;
    if (me == null) throw Exception('Sesi tidak valid.');
    final clean = text.trim();
    if (clean.isEmpty) return;

    if (!ApiConfig.useMock) {
      final saved = await _api.createChat(ChatMessage(
        id: 'temp',
        pesananId: pesananId,
        senderId: me.id,
        senderNama: me.nama,
        senderRole: me.role,
        text: clean,
        waktu: DateTime.now(),
      ));
      if (!chats.any((c) => c.id == saved.id)) {
        chats.add(saved);
      } else {
        final i = chats.indexWhere((c) => c.id == saved.id);
        chats[i] = saved;
      }
      save();
      _bumpChat();
      return;
    }

    final msg = ChatMessage(
      id: 'c${DateTime.now().microsecondsSinceEpoch}',
      pesananId: pesananId,
      senderId: me.id,
      senderNama: me.nama,
      senderRole: me.role,
      text: clean,
      waktu: DateTime.now(),
    );
    chats.add(msg);
    save();
    _bumpChat();
  }

  static Future<void> markRead(String pid, String myId) async {
    for (final c in chats) {
      if (c.pesananId == pid && c.senderId != myId) c.readByReceiver = true;
    }
    save();
    _bumpChat();
    if (ApiConfig.useMock) return;
    try {
      await _api.markChatRead(pid);
    } catch (_) {
      // Non-kritis: status baca akan tersinkron saat refresh berikutnya.
    }
  }

  /// Buat pesanan. Mode API mengirim item + voucher + usePoints; server
  /// menghitung harga, diskon, poin, dan stok secara otoritatif.
  static Future<Pesanan> placeOrder({
    required String paymentMethod,
    String? buktiBayarUrl,
    String? voucherKode,
    bool usePoints = false,
    String? catatan,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception('Sesi tidak valid.');
    if (cart.isEmpty) throw Exception('Keranjang masih kosong.');
    if (!tokoBuka) throw Exception('Kantin sedang tutup.');
    for (final ci in cart) {
      if (!ci.menu.tersedia || ci.qty > ci.menu.stok) {
        throw Exception('Stok ${ci.menu.nama} tidak mencukupi.');
      }
    }
    if (paymentMethod != 'Tunai' && (buktiBayarUrl == null || buktiBayarUrl.isEmpty)) {
      throw Exception('Bukti bayar wajib diunggah.');
    }

    if (!ApiConfig.useMock) {
      final order = await _api.createOrder(
        items: List<CartItem>.from(cart),
        paymentMethod: paymentMethod,
        buktiBayarUrl: buktiBayarUrl,
        voucherKode: voucherKode,
        usePoints: usePoints,
      );
      cart.clear();
      pesanans.removeWhere((p) => p.id == order.id);
      pesanans.insert(0, order);
      _notifyStaff(order);
      save();
      await _refreshAfterMutation();
      return order;
    }

    // --- Mock lokal ---
    final subtotal = cart.fold(0, (a, b) => a + b.subtotal);
    var voucherDiscount = 0;
    if (voucherKode != null && voucherKode.trim().isNotEmpty) {
      final v = voucherByKode(voucherKode);
      if (v == null) throw Exception('Kode voucher tidak ditemukan.');
      if (!v.aktif) throw Exception('Voucher tidak aktif.');
      if (v.berlakuHingga != null && v.berlakuHingga!.isBefore(DateTime.now())) {
        throw Exception('Voucher sudah kedaluwarsa.');
      }
      if (subtotal < v.minBelanja) throw Exception('Minimal belanja Rp${v.minBelanja}.');
      voucherDiscount = v.hitungDiskon(subtotal);
      if (voucherDiscount <= 0) throw Exception('Voucher tidak berlaku untuk belanja ini.');
    }

    var pointsUsed = 0;
    var pointsDiscount = 0;
    if (usePoints) {
      final maxPoints = (subtotal - voucherDiscount) ~/ 10;
      pointsUsed = user.points < maxPoints ? user.points : maxPoints;
      pointsDiscount = pointsUsed * 10;
    }

    final order = Pesanan(
      id: 'p${DateTime.now().millisecondsSinceEpoch}',
      nomor: nextNomor(),
      customerId: 'c-${user.id}',
      userId: user.id,
      customerNama: user.nama,
      nim: user.identitas,
      username: user.email,
      kelas: user.kelas,
      waktu: DateTime.now(),
      items: cart
          .map((ci) => OrderItem(
                menuId: ci.menu.id,
                nama: ci.menu.nama,
                harga: ci.menu.harga,
                qty: ci.qty,
              ))
          .toList(),
      status: paymentMethod == 'Tunai' ? OrderStatus.menunggu : OrderStatus.verifikasi,
      metodeBayar: paymentMethod,
      buktiBayarUrl: buktiBayarUrl,
      subtotal: subtotal,
      diskonVoucher: voucherDiscount,
      diskonPoin: pointsDiscount,
      poinDipakai: pointsUsed,
      voucherKode: voucherKode,
    );

    reduceStock(List<CartItem>.from(cart));
    if (pointsUsed > 0) redeemPoints(user.id, pointsUsed);
    pesanans.insert(0, order);
    cart.clear();
    _notifyStaff(order);
    save();
    return order;
  }

  static void _notifyStaff(Pesanan p) {
    for (final u in users) {
      if (u.role == UserRole.admin || u.role == UserRole.kasir) {
        addNotification(
          userId: u.id,
          title: 'Pesanan Baru: ${p.nomor}',
          body: '${p.customerNama} • ${p.items.length} item • ${p.total}',
        );
      }
    }
  }

  /// Perbarui status pesanan. Mode API menunggu server; mode mock lokal.
  static Future<void> updatePesananStatus(String pid, OrderStatus s) async {
    final i = pesanans.indexWhere((x) => x.id == pid);
    if (i == -1) return;

    if (!ApiConfig.useMock) {
      final updated = await _api.updateOrderStatus(pid, s);
      final idx = pesanans.indexWhere((x) => x.id == pid);
      if (idx != -1) pesanans[idx] = updated;
      addNotification(
        userId: updated.userId,
        title: 'Pesanan ${updated.nomor}',
        body: 'Status berubah menjadi ${statusLabel(s)}',
      );
      save();
      await _refreshAfterMutation();
      return;
    }

    final p = pesanans[i];
    final oldStatus = p.status;
    pesanans[i] = p.copyWith(status: s);
    addNotification(
      userId: p.userId,
      title: 'Pesanan ${p.nomor}',
      body: 'Status berubah menjadi ${statusLabel(s)}',
    );
    if (s == OrderStatus.selesai && oldStatus != OrderStatus.selesai) {
      final pts = p.total ~/ 1000;
      if (pts > 0) addPoints(p.userId, pts);
    }
    save();
  }

  // --- Notifikasi in-app ---
  static final List<Map<String, dynamic>> notifications = [];

  static void addNotification({required String userId, required String title, required String body}) {
    notifications.insert(0, {
      'id': 'n${DateTime.now().millisecondsSinceEpoch}',
      'userId': userId,
      'title': title,
      'body': body,
      'waktu': DateTime.now().toIso8601String(),
      'read': false,
    });
    save();
    if (currentUser?.id == userId) {
      LocalNotificationService.instance.show(title: title, body: body);
    }
  }

  static List<Map<String, dynamic>> notificationsFor(String userId) =>
      notifications.where((n) => n['userId'] == userId).toList();

  static int unreadNotifications(String userId) =>
      notifications.where((n) => n['userId'] == userId && n['read'] != true).length;

  static void markNotificationsRead(String userId) {
    for (final n in notifications) {
      if (n['userId'] == userId) n['read'] = true;
    }
    save();
  }

  /// Nomor pesanan berurutan untuk mode mock, format `NU-YYNNN`.
  static String nextNomor() {
    final prefix = 'NU-${(DateTime.now().year % 100).toString().padLeft(2, '0')}';
    var maxSeq = 0;
    for (final p in pesanans) {
      if (p.nomor.startsWith(prefix)) {
        final seq = int.tryParse(p.nomor.substring(prefix.length)) ?? 0;
        if (seq > maxSeq) maxSeq = seq;
      }
    }
    return '$prefix${(maxSeq + 1).toString().padLeft(3, '0')}';
  }

  // --- Persistensi lokal (tanpa backend) ---
  static const _kUsers = 'store_users';
  static const _kMenus = 'store_menus';
  static const _kPesanan = 'store_pesanan';
  static const _kChats = 'store_chats';
  static const _kCart = 'store_cart';
  static const _kNotif = 'store_notifications';
  static const _kReviews = 'store_reviews';
  static const _kVouchers = 'store_vouchers';
  static const _kFavorites = 'store_favorites';
  static const _kSettings = 'store_settings';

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
        final defaults = {for (final d in menus) d.id: d.fotoUrl};
        final list = (jsonDecode(menusRaw) as List)
            .map((e) => MenuItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (list.isNotEmpty) {
          menus
            ..clear()
            ..addAll(list);
          for (final m in menus) {
            final f = m.fotoUrl;
            final def = defaults[m.id];
            if ((f == null || f.isEmpty || f.contains('images.unsplash.com') || f.contains('coresg-normal.trae.ai')) && def != null) {
              m.fotoUrl = def;
            }
          }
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

    final notifRaw = AppStorage.getString(_kNotif);
    if (notifRaw != null) {
      try {
        notifications
          ..clear()
          ..addAll((jsonDecode(notifRaw) as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList());
      } catch (_) {}
    }

    final reviewsRaw = AppStorage.getString(_kReviews);
    if (reviewsRaw != null) {
      try {
        reviews
          ..clear()
          ..addAll((jsonDecode(reviewsRaw) as List)
              .map((e) => Review.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList());
      } catch (_) {}
    }

    final vouchersRaw = AppStorage.getString(_kVouchers);
    if (vouchersRaw != null) {
      try {
        vouchers
          ..clear()
          ..addAll((jsonDecode(vouchersRaw) as List)
              .map((e) => Voucher.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList());
      } catch (_) {}
    }

    final favRaw = AppStorage.getString(_kFavorites);
    if (favRaw != null) {
      try {
        _favorites.clear();
        final map = jsonDecode(favRaw) as Map;
        map.forEach((k, v) {
          _favorites[k.toString()] = (v as List).map((e) => e.toString()).toSet();
        });
      } catch (_) {}
    }

    final settingsRaw = AppStorage.getString(_kSettings);
    if (settingsRaw != null) {
      try {
        final m = jsonDecode(settingsRaw) as Map;
        tokoBuka = m['tokoBuka'] ?? tokoBuka;
        jamBuka = m['jamBuka'] ?? jamBuka;
        jamTutup = m['jamTutup'] ?? jamTutup;
        namaKantin = m['namaKantin'] ?? namaKantin;
        alamatKantin = m['alamatKantin'] ?? alamatKantin;
        deskripsiKantin = m['deskripsiKantin'] ?? deskripsiKantin;
        tampilMenuHabis = m['tampilMenuHabis'] ?? tampilMenuHabis;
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
      AppStorage.setString(_kNotif, jsonEncode(notifications));
      AppStorage.setString(_kReviews, jsonEncode(reviews.map((e) => e.toJson()).toList()));
      AppStorage.setString(_kVouchers, jsonEncode(vouchers.map((e) => e.toJson()).toList()));
      AppStorage.setString(
        _kFavorites,
        jsonEncode(_favorites.map((k, v) => MapEntry(k, v.toList()))),
      );
      AppStorage.setString(
        _kSettings,
        jsonEncode({
          'tokoBuka': tokoBuka,
          'jamBuka': jamBuka,
          'jamTutup': jamTutup,
          'namaKantin': namaKantin,
          'alamatKantin': alamatKantin,
          'deskripsiKantin': deskripsiKantin,
          'tampilMenuHabis': tampilMenuHabis,
        }),
      );
    } catch (_) {}
  }
}
