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
      // Voucher & review bisa di-load lazy, tapi load awal untuk kecepatan.
      try {
        final v = await _api.fetchVouchers();
        vouchers
          ..clear()
          ..addAll(v);
      } catch (_) {}
      connectSocket();
    } catch (_) {
      // Gagal sinkronisasi: pertahankan data lokal yang sudah ada.
    }
  }

  // --- WebSocket (real-time order update) ---
  static socket_io.Socket? _socket;

  /// Hubungkan ke server Socket.IO untuk menerima update status pesanan real-time.
  static void connectSocket() {
    if (ApiConfig.useMock) return;
    if (_socket != null && _socket!.connected) return;
    try {
      _socket = socket_io.io(ApiConfig.socketUrl, <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': true,
      });
      _socket!.onConnect((_) {
        final me = currentUser;
        if (me != null) {
          _socket!.emit('join', me.id);
          if (me.role == UserRole.admin || me.role == UserRole.kasir) {
            _socket!.emit('join-staff');
          }
        }
      });
      _socket!.on('order:update', (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final id = (map['id'] ?? map['_id'])?.toString();
        if (id == null) return;
        final i = pesanans.indexWhere((p) => p.id == id);
        final newStatus = OrderStatus.values.firstWhere(
          (s) => s.name == map['status'],
          orElse: () => OrderStatus.menunggu,
        );
        if (i != -1) {
          pesanans[i] = pesanans[i].copyWith(status: newStatus);
          // Tambahkan notifikasi untuk customer yang bersangkutan.
          addNotification(
            userId: map['userId']?.toString() ?? pesanans[i].userId,
            title: 'Pesanan ${map['nomor'] ?? pesanans[i].nomor}',
            body: 'Status berubah menjadi ${statusLabel(newStatus)}',
          );
        }
        save();
      });
      // Chat real-time: terima pesan baru dari device lain.
      _socket!.on('chat:new', (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final msg = ChatMessage.fromJson(map);
        // Hindari duplikasi jika pesan sudah ada (dari _sync createChat).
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
    MenuItem(id: 'm1', nama: 'Ayam Geprek Sambal', harga: 18000, deskripsi: 'Ayam krispi + sambal bawang pedas', kategori: 'Makanan', tersedia: true, stok: 100, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20ayam%20geprek%20crispy%20fried%20chicken%20with%20spicy%20sambal%20close%20up%20food%20photography&image_size=square'),
    MenuItem(id: 'm2', nama: 'Nasi Goreng Special', harga: 20000, deskripsi: 'Telur, ayam suwir, kerupuk', kategori: 'Makanan', tersedia: true, stok: 100, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20nasi%20goreng%20fried%20rice%20with%20fried%20egg%20and%20chicken%20food%20photography&image_size=square'),
    MenuItem(id: 'm3', nama: 'Mie Ayam Bakso', harga: 16000, deskripsi: 'Mie kenyal + ayam + bakso sapi', kategori: 'Makanan', tersedia: false, stok: 0, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20mie%20ayam%20bakso%20noodle%20soup%20with%20meatballs%20food%20photography&image_size=square'),
    MenuItem(id: 'm4', nama: 'Es Teh Manis', harga: 6000, deskripsi: 'Teh segar gula aren', kategori: 'Minuman', tersedia: true, stok: 100, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20iced%20sweet%20tea%20es%20teh%20manis%20in%20a%20glass%20with%20ice%20food%20photography&image_size=square'),
    MenuItem(id: 'm5', nama: 'Kopi Susu Gula Aren', harga: 14000, deskripsi: 'Espresso + susu + aren', kategori: 'Minuman', tersedia: true, stok: 100, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20iced%20coffee%20with%20palm%20sugar%20es%20kopi%20susu%20food%20photography&image_size=square'),
    MenuItem(id: 'm6', nama: 'Roti Bakar Coklat', harga: 12000, deskripsi: 'Roti panggang coklat keju', kategori: 'Snack', tersedia: true, stok: 100, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20chocolate%20and%20cheese%20toasted%20bread%20roti%20bakar%20food%20photography&image_size=square'),
    MenuItem(id: 'm7', nama: 'Dimsum Ayam 4pcs', harga: 15000, deskripsi: 'Dimsum kukus saus mentai', kategori: 'Snack', tersedia: true, stok: 100, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=steamed%20chicken%20dimsum%20dumplings%20with%20mentai%20sauce%20food%20photography&image_size=square'),
    MenuItem(id: 'm8', nama: 'Air Mineral', harga: 4000, deskripsi: '600ml dingin', kategori: 'Minuman', tersedia: true, stok: 100, fotoUrl: 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=cold%20bottle%20of%20mineral%20water%20product%20photography&image_size=square'),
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

  /// Kurangi stok secara lokal untuk feedback UI segera.
  /// Pengurangan stok di server ditangani atomik oleh endpoint `POST /api/orders`
  /// sehingga tidak perlu sync `saveMenu` terpisah (hindari double-reduction).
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
  static String jamBuka = '07:00';
  static String jamTutup = '17:00';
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

  // --- Review & Rating ---
  static final List<Review> reviews = [];

  static List<Review> reviewsFor(String menuId) =>
      reviews.where((r) => r.menuId == menuId).toList()..sort((a, b) => b.waktu.compareTo(a.waktu));

  static void addReview(Review r) {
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
    _sync(() => _api.createReview(r));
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

  static void addVoucher(Voucher v) {
    vouchers.add(v);
    save();
    _sync(() => _api.createVoucher(v));
  }

  static void deleteVoucher(String id) {
    vouchers.removeWhere((v) => v.id == id);
    save();
    _sync(() => _api.deleteVoucher(id));
  }

  /// Hitung diskon untuk voucher tertentu di total belanja.
  /// Mengembalikan 0 jika voucher tidak valid/habis masa berlaku.
  static int diskonVoucher(Voucher? v, int total) {
    if (v == null) return 0;
    if (!v.aktif) return 0;
    if (v.berlakuHingga != null && v.berlakuHingga!.isBefore(DateTime.now())) return 0;
    return v.hitungDiskon(total);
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

  // --- Poin Loyalti ---
  static void addPoints(String userId, int amount) {
    final i = users.indexWhere((u) => u.id == userId);
    if (i != -1) {
      users[i].points += amount;
      save();
    }
  }

  static int redeemPoints(String userId, int pointsToUse) {
    // 100 poin = Rp1.000 diskon. Mengembalikan nominal diskon.
    final i = users.indexWhere((u) => u.id == userId);
    if (i == -1) return 0;
    final used = pointsToUse.clamp(0, users[i].points);
    users[i].points -= used;
    save();
    return used * 10; // 100 poin -> Rp1.000
  }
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

  /// Upload gambar menu ke server. Pada mode mock mengembalikan data URL apa adanya.
  static Future<String> uploadMenuImage(String dataUrl) => _api.uploadImage(dataUrl);
  static List<ChatMessage> chatFor(String id)=> chats.where((c)=>c.pesananId==id).toList()..sort((a,b)=>a.waktu.compareTo(b.waktu));
  static int unreadFor(String pid,String myId)=> chats.where((c)=>c.pesananId==pid && c.senderId!=myId && !c.readByReceiver).length;
  static void sendChat({required String pesananId, required String text}){ final me=currentUser!; final msg=ChatMessage(id:'c${DateTime.now().millisecondsSinceEpoch}', pesananId:pesananId, senderId:me.id, senderNama:me.nama, senderRole:me.role, text:text.trim(), waktu:DateTime.now()); chats.add(msg); save(); _bumpChat(); _sync(() => _api.createChat(msg)); if (_socket != null && _socket!.connected) _socket!.emit('chat:new', msg.toJson()); }
  static void markRead(String pid,String myId){ for(final c in chats){ if(c.pesananId==pid && c.senderId!=myId) c.readByReceiver=true; } save(); _bumpChat(); _sync(() => _api.markChatRead(pid, myId)); if (_socket != null && _socket!.connected) _socket!.emit('chat:read', {'pesananId': pid, 'senderId': myId}); }
  static void updatePesananStatus(String pid, OrderStatus s) {
    final i = pesanans.indexWhere((x) => x.id == pid);
    if (i != -1) {
      final p = pesanans[i];
      pesanans[i] = p.copyWith(status: s);
      addNotification(
        userId: p.userId,
        title: 'Pesanan ${p.nomor}',
        body: 'Status berubah menjadi ${statusLabel(s)}',
      );
      // Beri poin loyalti saat pesanan selesai (1 poin per Rp1.000).
      if (s == OrderStatus.selesai) {
        final pts = (p.total ~/ 1000);
        if (pts > 0) addPoints(p.userId, pts);
      }
    }
    save();
    _sync(() => _api.updateOrderStatus(pid, s));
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
    // Tampilkan notifikasi lokal hanya untuk user yang sedang login.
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

  /// Nomor pesanan berurutan, format `NU-YYNNN` (mis. NU-24001).
  /// Urutan dihitung dari nomor terbesar untuk tahun berjalan.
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

  static void addPesanan(Pesanan p) {
    pesanans.add(p);
    // Beri tahu admin & kasir bahwa ada pesanan baru masuk.
    for (final u in users) {
      if (u.role == UserRole.admin || u.role == UserRole.kasir) {
        addNotification(
          userId: u.id,
          title: 'Pesanan Baru: ${p.nomor}',
          body: '${p.customerNama} • ${p.items.length} item • ${p.total}',
        );
      }
    }
    save();
    _sync(() => _api.createOrder(p));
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
          // Perbarui gambar bawaan yang masih kosong atau memakai URL lama (Unsplash).
          for (final m in menus) {
            final f = m.fotoUrl;
            final def = defaults[m.id];
            if ((f == null || f.isEmpty || f.contains('images.unsplash.com')) && def != null) {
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
