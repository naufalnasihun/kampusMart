import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aplikasi_pertama/app_models.dart';
import 'package:aplikasi_pertama/core/storage.dart';
import 'package:aplikasi_pertama/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init(useSecureStorage: false);
  });

  group('AuthService (mode mock)', () {
    test('login sukses dengan akun admin dan menyimpan token', () async {
      final user = await AuthService().login(email: 'admin@unhasy.ac.id', password: 'admin123');
      expect(user.role, UserRole.admin);
      expect(AppStorage.token, isNotNull);
    });

    test('login gagal saat password salah', () async {
      await expectLater(
        AuthService().login(email: 'admin@unhasy.ac.id', password: 'salah'),
        throwsException,
      );
    });

    test('logout membersihkan sesi', () async {
      await AuthService().login(email: '210701001', password: 'budi123');
      expect(AppStorage.token, isNotNull);
      await AuthService().logout();
      expect(AppStorage.token, isNull);
    });
  });
}
