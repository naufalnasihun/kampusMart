import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aplikasi_pertama/app_models.dart';
import 'package:aplikasi_pertama/app_store.dart';
import 'package:aplikasi_pertama/core/storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init(useSecureStorage: false);
    AppStore.cart = [];
    AppStore.vouchers.clear();
    AppStore.pesanans.clear();
    AppStore.menus.removeWhere((m) => m.id == 'test-order-menu');

    final user = AppStore.users.firstWhere((u) => u.id == 'u3');
    user.points = 100;
    AppStore.currentUser = user;
    AppStore.tokoBuka = true;
  });

  MenuItem testMenu({int stok = 10}) {
    final menu = MenuItem(
      id: 'test-order-menu',
      nama: 'Menu Test',
      harga: 20000,
      deskripsi: 'Untuk pengujian',
      kategori: 'Makanan',
      tersedia: stok > 0,
      stok: stok,
    );
    AppStore.menus.insert(0, menu);
    return menu;
  }

  group('AppStore.placeOrder (mode mock)', () {
    test('menghitung voucher dan poin, mengurangi stok, lalu menyimpan order', () async {
      final menu = testMenu(stok: 10);
      AppStore.addToCart(menu);
      AppStore.addToCart(menu);
      expect(AppStore.cart.single.qty, 2);
      AppStore.vouchers.add(Voucher(
        id: 'v-test',
        kode: 'DISC10',
        nama: 'Diskon 10%',
        diskonPersen: 10,
        minBelanja: 0,
      ));

      final order = await AppStore.placeOrder(
        paymentMethod: 'Tunai',
        voucherKode: 'DISC10',
        usePoints: true,
      );

      expect(order.subtotal, 40000);
      expect(order.diskonVoucher, 4000);
      expect(order.poinDipakai, 100);
      expect(order.diskonPoin, 1000);
      expect(order.total, 35000);
      expect(order.status, OrderStatus.menunggu);

      expect(AppStore.cart, isEmpty);
      expect(menu.stok, 8);
      expect(AppStore.currentUser!.points, 0);
      expect(AppStore.pesanans.first.id, order.id);
      expect(AppStore.pesanans.first.total, 35000);
    });

    test('voucher tidak valid membuat order gagal tanpa mengosongkan keranjang', () async {
      final menu = testMenu();
      AppStore.addToCart(menu);
      final before = AppStore.pesanans.length;

      await expectLater(
        AppStore.placeOrder(paymentMethod: 'Tunai', voucherKode: 'TIDAKADA'),
        throwsA(predicate((e) => e.toString().contains('tidak ditemukan'))),
      );

      expect(AppStore.cart.length, 1);
      expect(AppStore.pesanans.length, before);
      expect(menu.stok, 10);
    });

    test('stok tidak cukup ditolak sebelum order dibuat', () async {
      final menu = testMenu(stok: 1);
      AppStore.addToCart(menu);
      menu.stok = 0;
      menu.tersedia = false;
      final before = AppStore.pesanans.length;

      await expectLater(
        AppStore.placeOrder(paymentMethod: 'Tunai'),
        throwsA(predicate((e) => e.toString().contains('Stok'))),
      );

      expect(AppStore.cart.length, 1);
      expect(AppStore.pesanans.length, before);
    });
  });
}
