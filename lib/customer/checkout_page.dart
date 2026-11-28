import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/app_theme.dart';
import '../app_store.dart';
import '../app_models.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  String _metode = 'Tunai';
  Uint8List? _imageBytes;
  String? _imagePath;
  final _picker = ImagePicker();

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _imagePath = picked.path;
    });
  }

  void _submitOrder() {
    if (_metode != 'Tunai' && _imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Harap upload bukti bayar')));
      return;
    }

    final user = AppStore.currentUser;
    if (user == null) return;

    final newPesanan = Pesanan(
      id: 'p${DateTime.now().millisecondsSinceEpoch}',
      nomor: AppStore.nextNomor(),
      customerId: user.id,
      userId: user.id,
      customerNama: user.nama,
      nim: user.identitas,
      username: user.email,
      kelas: user.kelas,
      waktu: DateTime.now(),
      status: OrderStatus.menunggu,
      metodeBayar: _metode,
      buktiBayarUrl: _imagePath,
      items: AppStore.cart.map((c) => OrderItem(
        menuId: c.menu.id,
        nama: c.menu.nama,
        harga: c.menu.harga,
        qty: c.qty,
      )).toList(),
    );

    AppStore.reduceStock(AppStore.cart);
    AppStore.addPesanan(newPesanan);
    AppStore.clearCart();
    
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pesanan berhasil dibuat!')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pilih Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: _metode,
              onChanged: (val) => setState(() => _metode = val!),
              child: Column(
                children: [
                  for (final m in ['Tunai', 'Transfer Bank', 'QRIS'])
                    RadioListTile<String>(title: Text(m), value: m),
                ],
              ),
            ),
            if (_metode != 'Tunai') ...[
              const SizedBox(height: 20),
              const Text('Upload Bukti Bayar', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.line)),
                  child: _imageBytes == null 
                    ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo, size: 40), Text('Pilih Foto')]))
                    : Image.memory(_imageBytes!, fit: BoxFit.cover),
                ),
              ),
            ],
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(onPressed: _submitOrder, child: const Text('Konfirmasi Pesanan')),
            ),
          ],
        ),
      ),
    );
  }
}