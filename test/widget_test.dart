// Smoke test aplikasi Nongkrongin Univ.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aplikasi_pertama/main.dart';

void main() {
  testWidgets('Splash animasi tampil lalu berpindah ke halaman login',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Teks splash sudah ada di widget tree sejak frame pertama.
    expect(find.text('Nongkrongin_Univ'), findsOneWidget);
    expect(find.text('Temukan Tempat, Temukan Cerita'), findsOneWidget);

    // Selesaikan animasi 4,2 detik + transisi rute.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Tanpa sesi tersimpan, aplikasi masuk ke halaman login.
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Masuk Akun'), findsOneWidget);
  });
}
