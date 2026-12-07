import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aplikasi_pertama/app_models.dart';
import 'package:aplikasi_pertama/core/storage.dart';
import 'package:aplikasi_pertama/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init(useSecureStorage: false);
    AppStorage.token = 'test-token';
  });

  group('ApiService', () {
    test('fetchMenus mengirim Authorization dan mem-parsing id numerik', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode([
            {
              'id': 7,
              'nama': 'Nasi Goreng',
              'harga': 20000,
              'deskripsi': 'Enak',
              'kategori': 'Makanan',
              'tersedia': 1,
              'stok': 5,
              'gambar': '/api/uploads/abc',
            }
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final menus = await ApiService(client: client).fetchMenus();

      expect(captured.method, 'GET');
      expect(captured.headers['Authorization'], 'Bearer test-token');
      expect(captured.url.path, endsWith('/api/menus'));
      expect(captured.url.queryParameters['limit'], '500');
      expect(menus.single.id, '7');
      expect(menus.single.harga, 20000);
      // MySQL mengirim tinyint 1 untuk boolean.
      expect(menus.single.tersedia, true);
    });

    test('createOrder hanya mengirim menuId/qty dan mem-parsing diskon', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'order': {
              'id': '99',
              'nomor': 'NU-26001',
              'userId': '3',
              'customerNama': 'Budi',
              'nim': '210701001',
              'username': 'budi@unhasy.ac.id',
              'kelas': 'TI-3A',
              'createdAt': DateTime.now().toIso8601String(),
              'status': 'menunggu',
              'paymentMethod': 'Tunai',
              'items': [
                {'menuId': '7', 'nama': 'Nasi Goreng', 'harga': 20000, 'qty': 2}
              ],
              'subtotal': 40000,
              'diskonVoucher': 4000,
              'diskonPoin': 1000,
              'poinDipakai': 100,
              'voucherKode': 'HEMAT10',
            }
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });

      final menu = MenuItem(
        id: '7',
        nama: 'Nasi Goreng',
        harga: 20000,
        deskripsi: '',
        kategori: 'Makanan',
        stok: 10,
      );
      final order = await ApiService(client: client).createOrder(
        items: [CartItem(menu: menu, qty: 2)],
        paymentMethod: 'Tunai',
        voucherKode: 'HEMAT10',
        usePoints: true,
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      final items = body['items'] as List;
      expect(captured.method, 'POST');
      expect(captured.headers['Authorization'], 'Bearer test-token');
      expect(items.single, {'menuId': '7', 'qty': 2});
      // Client tidak boleh mengirim harga/nama yang bisa dimanipulasi.
      expect((items.single as Map).containsKey('harga'), isFalse);
      expect(body['voucherKode'], 'HEMAT10');
      expect(body['usePoints'], true);

      expect(order.id, '99');
      expect(order.subtotal, 40000);
      expect(order.diskonVoucher, 4000);
      expect(order.diskonPoin, 1000);
      expect(order.poinDipakai, 100);
      expect(order.total, 35000);
    });

    test('respons 401 menjadi ApiException dengan pesan server', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'Token tidak valid.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      await expectLater(
        ApiService(client: client).fetchMe(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.isUnauthorized, 'isUnauthorized', true)
              .having((e) => e.message, 'message', 'Token tidak valid.'),
        ),
      );
    });
  });
}
