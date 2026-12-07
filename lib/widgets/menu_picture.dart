import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../app_models.dart';
import 'ui.dart';

/// Gambar menu dari data URL, asset bundle, atau URL jaringan.
///
/// Asset dipakai untuk foto menu yang harus ikut terbawa saat aplikasi
/// di-build. Contoh: `assets/menu/ayam-geprek.jpg`.
Widget menuPicture(
  MenuItem m, {
  BoxFit fit = BoxFit.cover,
  Widget? placeholder,
}) {
  final icon = m.kategori == 'Minuman'
      ? Icons.local_cafe_rounded
      : Icons.restaurant_rounded;
  return menuImageSource(
    m.fotoUrl,
    fit: fit,
    placeholder: placeholder ?? foodPlaceholder(icon),
  );
}

/// Versi umum untuk sumber gambar yang belum dibungkus [MenuItem].
Widget menuImageSource(
  String? source, {
  BoxFit fit = BoxFit.cover,
  Widget? placeholder,
}) {
  final fallback = placeholder ?? foodPlaceholder(Icons.restaurant_rounded);
  final src = source?.trim();
  if (src == null || src.isEmpty) return fallback;

  if (src.startsWith('data:')) {
    try {
      final comma = src.indexOf(',');
      if (comma == -1) return fallback;
      return Image.memory(
        base64Decode(src.substring(comma + 1)),
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    } catch (_) {
      return fallback;
    }
  }

  if (src.startsWith('assets/') || src.startsWith('packages/')) {
    return Image.asset(
      src,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  return CachedNetworkImage(
    imageUrl: src,
    fit: fit,
    placeholder: (_, _) => fallback,
    errorWidget: (_, _, _) => fallback,
  );
}
