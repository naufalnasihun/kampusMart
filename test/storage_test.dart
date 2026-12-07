import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aplikasi_pertama/core/storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('token tidak pernah ditulis ke SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    // Mode test: secure storage platform tidak tersedia, token hanya di memori.
    await AppStorage.init(useSecureStorage: false);

    AppStorage.token = 'rahasia-token';
    final prefs = await SharedPreferences.getInstance();

    expect(AppStorage.token, 'rahasia-token');
    expect(prefs.getString('token'), isNull);

    await AppStorage.clear();
    expect(AppStorage.token, isNull);
    expect(prefs.getString('token'), isNull);
  });

  test('token lama di SharedPreferences dimigrasikan lalu dihapus', () async {
    SharedPreferences.setMockInitialValues({'token': 'token-lama'});
    await AppStorage.init(useSecureStorage: false);

    expect(AppStorage.token, 'token-lama');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('token'), isNull);
  });
}
