import 'dart:io';
import 'package:flutter/material.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/ui.dart';
import '../../app_models.dart';
import '../../features/receipt/receipt_page.dart';
import '../../features/chat/chat_sheet.dart';

class OrderDetailPage extends StatelessWidget {
  final Pesanan pesanan;
  const OrderDetailPage({super.key, required this.pesanan});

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
                  decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Text(p.nomor, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)), const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)), child: Text(statusLabel(p.status), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.primary)))]),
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
                            child: p.buktiBayarUrl!.startsWith('http') 
                              ? Image.network(p.buktiBayarUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Center(child: Text('Gagal memuat gambar bukti bayar')))
                              : Image.file(File(p.buktiBayarUrl!), fit: BoxFit.cover, errorBuilder: (_, _, _) => const Center(child: Text('Gagal memuat gambar bukti bayar'))),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                // identitas mahasiswa — dari customers → users
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(children: [Icon(Icons.person_rounded, size: 18, color: AppTheme.primary), SizedBox(width: 8), Text('Identitas Mahasiswa', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13))]),
                        const SizedBox(height: 4),
                        const Text('Dari tabel customers (user_id → users). Tidak minta isi ulang jika sudah ada.', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                        const Divider(height: 16),
                        _kv('Nama Lengkap', p.customerNama),
                        const SizedBox(height: 8),
                        _kv('NIM', p.nim),
                        const SizedBox(height: 8),
                        _kv('Username / Email', p.username),
                        if (p.kelas != null) ...[const SizedBox(height: 8), _kv('Kelas', p.kelas!)],
                        const SizedBox(height: 8),
                        _kv('Tanggal & Waktu', _fmtFull(p.waktu)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // rincian
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Rincian Pesanan', style: TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.line)),
                          child: Row(children: const [
                            Expanded(flex: 5, child: Text('Menu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                            SizedBox(width: 8),
                            SizedBox(width: 36, child: Text('Jml', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                            SizedBox(width: 8),
                            SizedBox(width: 80, child: Text('Harga', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                            SizedBox(width: 8),
                            SizedBox(width: 90, child: Text('Subtotal', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        for (final it in p.items) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                            child: Row(children: [
                              Expanded(flex: 5, child: Text(it.nama, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                              const SizedBox(width: 8),
                              SizedBox(width: 36, child: Text('x${it.qty}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13))),
                              const SizedBox(width: 8),
                              SizedBox(width: 80, child: Text(rupiah(it.harga), textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, color: AppTheme.muted))),
                              const SizedBox(width: 8),
                              SizedBox(width: 90, child: Text(rupiah(it.subtotal), textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
                            ]),
                          ),
                          if (it != p.items.last) const Divider(height: 1),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                          child: Row(children: [const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.4)), const Spacer(), Text(rupiah(p.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.primary))]),
                        ),
                        const SizedBox(height: 8),
                        Row(children: [const Text('Status', style: TextStyle(fontSize: 12, color: AppTheme.muted)), const SizedBox(width: 8), badgeStatus(statusLabel(p.status))]),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFDE68A))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 28, height: 28, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFFDE68A))), child: const Icon(Icons.payments_rounded, size: 16, color: Color(0xFF92400E))),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Pembayaran dilakukan langsung di kantin saat pengambilan pesanan.', style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), fontWeight: FontWeight.w600))),
                  ]),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReceiptPage(pesanan: p))), icon: const Icon(Icons.print_rounded, size: 18), label: const Text('Cetak Struk')),
                  OutlinedButton.icon(onPressed: () => openChat(context, pesananId: p.id, nomor: p.nomor), icon: const Icon(Icons.chat_bubble_rounded, size: 18), label: const Text('Chat')),
                  OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Kembali')),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 140, child: Text(k, style: const TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w600))),
        const Text(':  ', style: TextStyle(color: AppTheme.muted)),
        Expanded(child: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink))),
      ]);
}

String _fmtFull(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  const b = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${two(d.day)} ${b[d.month - 1]} ${d.year}, ${two(d.hour)}:${two(d.minute)} WIB';
}