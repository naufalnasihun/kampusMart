import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import 'checkout_page.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  @override
  Widget build(BuildContext context) {
    final cart = AppStore.cart;
    if (cart.isEmpty) {
      return emptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'Keranjang kosong',
        subtitle: 'Belum ada menu yang dipilih. Jelajahi menu kantin lalu tambahkan ke keranjang.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Keranjang', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        const Text('Periksa kembali pesanan Anda sebelum melanjutkan pembayaran.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: cart.length,
          itemBuilder: (_, i) {
            final item = cart[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.menu.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text(rupiah(item.menu.harga), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => setState(() => AppStore.removeFromCart(item.menu.id)),
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        ),
                        Text(item.qty.toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        IconButton(
                          onPressed: () => setState(() => AppStore.addToCart(item.menu)),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                  Text(
                    rupiah(cart.fold(0, (s, c) => s + c.menu.harga * c.qty)),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CheckoutPage()),
                ).then((_) => setState(() {})),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Lanjut Pembayaran'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
