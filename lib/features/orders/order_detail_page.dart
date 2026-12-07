import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/ui.dart';
import '../../app_models.dart';
import '../../app_store.dart';
import '../../features/receipt/receipt_page.dart';
import '../../features/chat/chat_sheet.dart';

class OrderDetailPage extends StatelessWidget {
  final Pesanan pesanan;
  const OrderDetailPage({super.key, required this.pesanan});

  /// Tampilkan bukti bayar dari URL server, data URL, atau path lokal.
  Widget _buktiBayarImage(String src) {
    final error = const Center(child: Text('Gagal memuat gambar bukti bayar'));
    if (src.startsWith('data:')) {
      try {
        return Image.memory(base64Decode(src.split(',').last), fit: BoxFit.cover, errorBuilder: (_, _, _) => error);
      } catch (_) {
        return error;
      }
    }
    if (src.startsWith('http')) {
      return Image.network(src, fit: BoxFit.cover, errorBuilder: (_, _, _) => error);
    }
    return Image.file(File(src), fit: BoxFit.cover, errorBuilder: (_, _, _) => error);
  }

  @override
  Widget build(BuildContext context) {
    final p = pesanan;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        title: Text(p.nomor, style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(tooltip: 'Chat', onPressed: () => openChat(context, pesananId: p.id, nomor: p.nomor), icon: const Icon(Icons.chat_bubble_rounded)),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: p.status == OrderStatus.dibatalkan ? AppTheme.error : AppTheme.primary, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Text(p.nomor, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)), const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)), child: Text(statusLabel(p.status), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: p.status == OrderStatus.dibatalkan ? AppTheme.error : AppTheme.primary)))]),
                      const SizedBox(height: 4),
                      Text(_fmtFull(p.waktu), style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12)),
                      const SizedBox(height: 2),
                      Text('${p.items.length} item • ${rupiah(p.total)}', style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 13, fontWeight: FontWeight.w700)),
                    ])),
                    const SizedBox(width: 12),
                    SizedBox(height: 40, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppTheme.primary, padding: const EdgeInsets.symmetric(horizontal: 14)), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReceiptPage(pesanan: p))), icon: const Icon(Icons.print_rounded, size: 18), label: const Text('Cetak Struk'))),
                  ]),
                ),
                const SizedBox(height: 12),
                if (p.buktiBayarUrl != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(children: [Icon(Icons.receipt_long_rounded, size: 18, color: AppTheme.primary), SizedBox(width: 8), Text('Bukti Pembayaran', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13))]),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: _buktiBayarImage(p.buktiBayarUrl!),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _buildIdentitasCard(p),
                const SizedBox(height: 12),
                _buildRincianCard(p),
                const SizedBox(height: 12),
                _buildPaymentWarning(),
                const SizedBox(height: 12),
                _buildActions(context, p),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIdentitasCard(Pesanan p) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Row(children: [Icon(Icons.person_rounded, size: 18, color: AppTheme.primary), SizedBox(width: 8), Text('Identitas Mahasiswa', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13))]), const SizedBox(height: 4), Text('Dari tabel customers (user_id → users).', style: TextStyle(fontSize: 11, color: AppTheme.muted)), const Divider(height: 16), _kv('Nama Lengkap', p.customerNama), const SizedBox(height: 8), _kv('NIM', p.nim), const SizedBox(height: 8), _kv('Username / Email', p.username), if (p.kelas != null) ...[const SizedBox(height: 8), _kv('Kelas', p.kelas!)], const SizedBox(height: 8), _kv('Tanggal & Waktu', _fmtFull(p.waktu))])));
  Widget _buildRincianCard(Pesanan p) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Rincian Pesanan', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.line)),
                child: Column(
                  children: [
                    Row(children: [
                      Expanded(flex: 5, child: Text('Menu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                      const SizedBox(width: 8),
                      SizedBox(width: 36, child: Text('Jml', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                      const SizedBox(width: 8),
                      SizedBox(width: 80, child: Text('Harga', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                      const SizedBox(width: 8),
                      SizedBox(width: 90, child: Text('Subtotal', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                    ]),
                    const Divider(height: 18),
                    for (final it in p.items) ...[
                      Row(children: [
                        Expanded(flex: 5, child: Text(it.nama, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.ink))),
                        const SizedBox(width: 8),
                        SizedBox(width: 36, child: Text('${it.qty}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5))),
                        const SizedBox(width: 8),
                        SizedBox(width: 80, child: Text(rupiah(it.harga), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
                        const SizedBox(width: 8),
                        SizedBox(width: 90, child: Text(rupiah(it.subtotal), textAlign: TextAlign.right, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.ink))),
                      ]),
                      const SizedBox(height: 8),
                    ],
                    const Divider(height: 18),
                    Row(children: [
                      const Expanded(child: Text('Total', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
                      Text(rupiah(p.total), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppTheme.primary)),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  Widget _buildPaymentWarning() => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFDE68A))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 28, height: 28, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFFDE68A))), child: const Icon(Icons.payments_rounded, size: 16, color: Color(0xFF92400E))), const SizedBox(width: 10), const Expanded(child: Text('Pembayaran dilakukan langsung di kantin saat pengambilan pesanan.', style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), fontWeight: FontWeight.w600)))]));
  Future<void> _batalkanPesanan(BuildContext context) async {
    final p = pesanan;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Batalkan Pesanan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Text(
          'Yakin ingin membatalkan pesanan ${p.nomor}? Tindakan ini tidak dapat dikembalikan.',
          style: TextStyle(color: AppTheme.muted, fontSize: 13.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tidak')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await AppStore.updatePesananStatus(p.id, OrderStatus.dibatalkan);
      if (!context.mounted) return;
      showSuccess(context, 'Pesanan ${p.nomor} dibatalkan.');
      Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
      showError(context, raw.isEmpty ? 'Gagal membatalkan pesanan.' : raw);
    }
  }

  Widget _buildActions(BuildContext context, Pesanan p) {
    final canCancel = p.status == OrderStatus.menunggu || p.status == OrderStatus.verifikasi;
    return Wrap(spacing: 8, runSpacing: 8, children: [FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReceiptPage(pesanan: p))), icon: const Icon(Icons.print_rounded, size: 18), label: const Text('Cetak Struk')), OutlinedButton.icon(onPressed: () => openChat(context, pesananId: p.id, nomor: p.nomor), icon: const Icon(Icons.chat_bubble_rounded, size: 18), label: const Text('Chat')), if (canCancel) OutlinedButton.icon(onPressed: () => _batalkanPesanan(context), style: OutlinedButton.styleFrom(foregroundColor: AppTheme.error, side: const BorderSide(color: AppTheme.error)), icon: const Icon(Icons.close_rounded, size: 18), label: const Text('Batalkan Pesanan')), OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Kembali'))]);
  }


  Widget _kv(String k, String v) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 140, child: Text(k, style: TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w600))),
        Text(':  ', style: TextStyle(color: AppTheme.muted)),
        Expanded(child: Text(v, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink))),
      ]);
}

String _fmtFull(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  const b = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${two(d.day)} ${b[d.month - 1]} ${d.year}, ${two(d.hour)}:${two(d.minute)} WIB';
}