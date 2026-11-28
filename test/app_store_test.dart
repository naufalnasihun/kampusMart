import 'package:flutter_test/flutter_test.dart';

import 'package:aplikasi_pertama/app_store.dart';
import 'package:aplikasi_pertama/app_models.dart';

void main() {
  setUp(() {
    AppStore.cart = [];
  });

  group('Keranjang', () {
    test('menambah item baru menghasilkan qty 1', () {
      final menu = AppStore.menus.first;
      AppStore.addToCart(menu);
      expect(AppStore.cart.length, 1);
      expect(AppStore.cart.first.qty, 1);
    });

    test('menambah item yang sama menaikkan qty tanpa duplikat', () {
      final menu = AppStore.menus.first;
      AppStore.addToCart(menu);
      AppStore.addToCart(menu);
      expect(AppStore.cart.length, 1);
      expect(AppStore.cart.first.qty, 2);
    });

    test('qty tidak boleh melebihi stok', () {
      final menu = AppStore.menus.first;
      menu.stok = 2;
      AppStore.addToCart(menu);
      AppStore.addToCart(menu);
      AppStore.addToCart(menu); // ditolak karena melebihi stok
      expect(AppStore.cart.first.qty, 2);
      menu.stok = 10;
    });

    test('menu dengan stok habis tidak bisa ditambahkan', () {
      final menu = AppStore.menus.first;
      menu.stok = 0;
      AppStore.addToCart(menu);
      expect(AppStore.cart, isEmpty);
      menu.stok = 10;
    });

    test('clearCart mengosongkan keranjang', () {
      AppStore.addToCart(AppStore.menus.first);
      AppStore.clearCart();
      expect(AppStore.cart, isEmpty);
    });
  });

  group('Stok', () {
    test('reduceStock mengurangi stok dan menandai habis', () {
      final menu = AppStore.menus.first;
      menu.stok = 3;
      menu.tersedia = true;
      AppStore.reduceStock([CartItem(menu: menu, qty: 3)]);
      expect(menu.stok, 0);
      expect(menu.tersedia, isFalse);
      menu.stok = 10;
      menu.tersedia = true;
    });
  });

  group('Label status & role', () {
    test('statusLabel', () {
      expect(statusLabel(OrderStatus.siapDiambil), 'Siap Diambil');
      expect(statusLabel(OrderStatus.menunggu), 'Menunggu');
    });
    test('roleLabel', () {
      expect(roleLabel(UserRole.kasir), 'Kasir');
      expect(roleLabel(UserRole.customer), 'Customer');
    });
  });

  group('Serialisasi model', () {
    test('AppUser roundtrip', () {
      final u = AppUser(id: 'u9', nama: 'Tes', email: 'tes@unhasy.ac.id', password: 'x', role: UserRole.kasir, identitas: 'KSR009', kelas: 'TI-1A');
      final back = AppUser.fromJson(u.toJson());
      expect(back.id, 'u9');
      expect(back.role, UserRole.kasir);
      expect(back.kelas, 'TI-1A');
    });

    test('MenuItem roundtrip', () {
      final m = MenuItem(id: 'm9', nama: 'Bakso', harga: 12000, deskripsi: 'enak', kategori: 'Makanan', stok: 5);
      final back = MenuItem.fromJson(m.toJson());
      expect(back.nama, 'Bakso');
      expect(back.harga, 12000);
      expect(back.stok, 5);
    });

    test('Pesanan roundtrip beserta item', () {
      final p = Pesanan(
        id: 'p9',
        nomor: 'NU-99999',
        customerId: 'c9',
        userId: 'u3',
        customerNama: 'Budi',
        nim: '210701001',
        username: 'budi@x.test',
        waktu: DateTime(2026, 1, 2, 3, 4),
        items: [OrderItem(menuId: 'm1', nama: 'Ayam', harga: 18000, qty: 2)],
        status: OrderStatus.diproses,
      );
      final back = Pesanan.fromJson(p.toJson());
      expect(back.nomor, 'NU-99999');
      expect(back.status, OrderStatus.diproses);
      expect(back.items.single.qty, 2);
      expect(back.total, 36000);
    });
  });
}
