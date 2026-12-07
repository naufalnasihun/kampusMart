import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';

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
  final TextEditingController _voucherC = TextEditingController();
  String? _voucherKode;
  String? _voucherNama;
  int _diskonVoucher = 0;
  bool _usePoints = false;
  int _diskonPoints = 0;
  bool _checkingVoucher = false;
  bool _submitting = false;

  int get _subtotal => AppStore.cart.fold<int>(0, (s, c) => s + c.menu.harga * c.qty);

  int get _maxPointsDiscount {
    final user = AppStore.currentUser;
    if (user == null) return 0;
    final available = (user.points * 10).clamp(0, 1 << 31);
    final cap = (_subtotal - _diskonVoucher).clamp(0, 1 << 31);
    return available < cap ? available : cap;
  }

  String _clean(Object e) => e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();

  Future<void> _applyVoucher() async {
    final code = _voucherC.text.trim();
    if (code.isEmpty) return;
    setState(() => _checkingVoucher = true);
    try {
      final disc = await AppStore.validateVoucher(code, _subtotal);
      if (!mounted) return;
      setState(() {
        _voucherKode = code;
        _voucherNama = AppStore.voucherByKode(code)?.nama ?? code.toUpperCase();
        _diskonVoucher = disc;
        if (_usePoints) _diskonPoints = _maxPointsDiscount;
      });
      showSuccess(context, 'Voucher diterapkan: -${rupiah(disc)}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voucherKode = null;
        _voucherNama = null;
        _diskonVoucher = 0;
        _diskonPoints = _usePoints ? _maxPointsDiscount : 0;
      });
      showError(context, _clean(e));
    } finally {
      if (mounted) setState(() => _checkingVoucher = false);
    }
  }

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

  Future<void> _submitOrder() async {
    if (_submitting) return;
    // Cek status toko
    if (!AppStore.tokoBuka) {
      showError(context, 'Kantin sedang tutup.');
      return;
    }

    // Cek jam operasional dinamis
    final now = DateTime.now();
    final jamBuka = int.parse(AppStore.jamBuka.split(':')[0]);
    final jamTutup = int.parse(AppStore.jamTutup.split(':')[0]);
    
    if (now.hour < jamBuka || now.hour >= jamTutup) {
      showError(context, 'Kantin tutup. Jam operasional: ${AppStore.jamBuka} - ${AppStore.jamTutup}');
      return;
    }

    if (_metode != 'Tunai' && _imageBytes == null) {
      showError(context, 'Harap upload bukti bayar');
      return;
    }

    final user = AppStore.currentUser;
    if (user == null) return;

    setState(() => _submitting = true);

    // Unggah bukti bayar ke server agar admin/kasir bisa melihatnya.
    // Pada mode mock, data URL dikembalikan apa adanya.
    String? buktiUrl;
    try {
      if (_imageBytes != null) {
        final path = _imagePath?.toLowerCase() ?? '';
        final mime = path.endsWith('.png')
            ? 'image/png'
            : (path.endsWith('.webp') ? 'image/webp' : 'image/jpeg');
        final dataUrl = 'data:$mime;base64,${base64Encode(_imageBytes!)}';
        buktiUrl = await AppStore.uploadMenuImage(dataUrl);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showError(context, 'Gagal mengunggah bukti bayar. Silakan coba lagi.');
      return;
    }
    if (!mounted) return;

    try {
      final order = await AppStore.placeOrder(
        paymentMethod: _metode,
        buktiBayarUrl: buktiUrl,
        voucherKode: _voucherKode,
        usePoints: _usePoints,
      );
      if (!mounted) return;
      setState(() => _submitting = false);
      showSuccess(context, 'Pesanan ${order.nomor} berhasil dibuat!');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showError(context, _clean(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = _subtotal;
    final total = (subtotal - _diskonVoucher - _diskonPoints).clamp(0, 999999999);
    final user = AppStore.currentUser;
    final maxPointsDiscount = _maxPointsDiscount;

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
                  for (final m in ['Tunai', 'Transfer Bank', 'QRIS']) RadioListTile<String>(title: Text(m), value: m),
                ],
              ),
            ),
            if (_metode != 'Tunai') ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    Text(
                      _metode == 'QRIS' ? 'Scan QRIS Toko' : 'Informasi Transfer',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppTheme.primary),
                    ),
                    const SizedBox(height: 12),
                    if (_metode == 'QRIS') ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                        child: QrImageView(
                          data: 'QRIS|NONGKRONGIN-UNHASY|Kantin UNHASY|${rupiah(total)}',
                          version: QrVersions.auto,
                          size: 170,
                          backgroundColor: Colors.white,
                          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
                          dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text('Scan QR untuk membayar', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('Kantin UNHASY • ${rupiah(total)}', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                    ] else ...[
                      const Text('Bank BRI', style: TextStyle(fontWeight: FontWeight.w800)),
                      const Text('No. Rekening: 1234-5678-9012-345', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                      const Text('A.N. Kantin UNHASY Official', style: TextStyle(fontSize: 13)),
                    ],
                  ],
                ),
              ),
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
            const SizedBox(height: 24),
            // Voucher
            const Text('Voucher', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _voucherC,
                    decoration: const InputDecoration(hintText: 'Masukkan kode voucher', prefixIcon: Icon(Icons.local_offer_rounded)),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _checkingVoucher ? null : _applyVoucher,
                  child: _checkingVoucher
                      ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Pakai'),
                ),
              ],
            ),
            if (_voucherKode != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppTheme.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.success.withValues(alpha: 0.3))),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${_voucherNama ?? _voucherKode} -${rupiah(_diskonVoucher)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.success))),
                      GestureDetector(
                        onTap: () => setState(() {
                          _voucherKode = null;
                          _voucherNama = null;
                          _diskonVoucher = 0;
                          _diskonPoints = _usePoints ? _maxPointsDiscount : 0;
                          _voucherC.clear();
                        }),
                        child: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            // Poin loyalti
            if (user != null && user.points > 0) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Gunakan Poin (${user.points} poin = ${rupiah(maxPointsDiscount)})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                subtitle: const Text('Tukar poin jadi potongan harga', style: TextStyle(fontSize: 11)),
                value: _usePoints,
                onChanged: (v) => setState(() {
                  _usePoints = v;
                  _diskonPoints = v ? _maxPointsDiscount : 0;
                }),
              ),
              const SizedBox(height: 12),
            ],
            // Ringkasan
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
              child: Column(
                children: [
                  _row('Subtotal', rupiah(subtotal)),
                  if (_diskonVoucher > 0) _row('Diskon Voucher', '-${rupiah(_diskonVoucher)}', color: AppTheme.success),
                  if (_diskonPoints > 0) _row('Diskon Poin', '-${rupiah(_diskonPoints)}', color: AppTheme.success),
                  const Divider(),
                  _row('Total', rupiah(total), bold: true, color: AppTheme.primary, size: 16),
                ],
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _submitting ? null : _submitOrder,
                child: _submitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Konfirmasi Pesanan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color, double size = 13}) {
    final c = color ?? AppTheme.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: size, color: AppTheme.muted))),
          Text(value, style: TextStyle(fontSize: size, fontWeight: bold ? FontWeight.w900 : FontWeight.w600, color: c)),
        ],
      ),
    );
  }
}
