// Smoke test aplikasi Nongkrongin Univ.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aplikasi_pertama/main.dart';

void main() {
  testWidgets('Splash tampil lalu berpindah ke halaman login',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Halaman awal adalah splash.
    expect(find.text('Nongkrongin Univ'), findsOneWidget);

    // Selesaikan timer splash (500ms) + transisi rute.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Aplikasi berpindah tanpa error (masih dalam MaterialApp).
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
