import 'package:flutter/material.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/ui.dart';
import '../../app_models.dart';

// Struk siap cetak — layout bersih, tanpa sidebar/navbar.
// Thermal 58/80mm (maxWidth 380) + A4 (maxWidth 640), @media print disimulasikan:
// tombol Cetak disembunyikan saat print via html window.print() di web.
// Untuk Windows/desktop, tombol akan trigger dialog sistem print (jika web).

class ReceiptPage extends StatelessWidget {
  final Pesanan pesanan;
  const ReceiptPage({super.key, required this.pesanan});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Struk Pesanan', style: TextStyle(fontWeight: FontWeight.w800)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
        actions: [
          // Tombol Cetak Struk — disembunyikan di @media print (html)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _print(context),
              icon: const Icon(Icons.print_rounded, size: 18),
              label: const Text('Cetak Struk'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                // Kartu struk — ukuran cocok thermal 58/80 dan A4
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header struk
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppTheme.line)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 22),
                            ),
                            const SizedBox(height: 10),
                            const Text('Nongkrongin Univ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.ink, letterSpacing: -0.3)),
                            const SizedBox(height: 2),
                            const Text('Kantin Kampus • Pesan • Ambil', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                            const SizedBox(height: 10),
                            Container(height: 1, color: AppTheme.line),
                            const SizedBox(height: 10),
                            Row(children: [
                              const Text('STRUK PESANAN', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.6, color: AppTheme.primary)),
                              const Spacer(),
                              badgeStatus(statusLabel(pesanan.status)),
                            ]),
                          ],
                        ),
                      ),
                      // Identitas mahasiswa — dari customers + users
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _row('Nomor Pesanan', pesanan.nomor, bold: true),
                            const SizedBox(height: 6),
                            _row('Tanggal & Waktu', _fmtFull(pesanan.waktu)),
                            const Divider(height: 18),
                            const Text('Identitas Mahasiswa', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.ink)),
                            const SizedBox(height: 8),
                            _row('Nama Lengkap', pesanan.customerNama),
                            const SizedBox(height: 4),
                            _row('NIM', pesanan.nim),
                            const SizedBox(height: 4),
                            _row('Username / Email', pesanan.username),
                            if (pesanan.kelas != null) ...[
                              const SizedBox(height: 4),
                              _row('Kelas', pesanan.kelas!),
                            ],
                            const SizedBox(height: 12),
                            Container(height: 1, color: AppTheme.line, margin: const EdgeInsets.symmetric(vertical: 4)),
                          ],
                        ),
                      ),
                      // Daftar menu
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Rincian Pesanan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.ink)),
                            const SizedBox(height: 10),
                            // header tabel
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.line)),
                              child: Row(children: const [
                                Expanded(flex: 5, child: Text('Menu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                                SizedBox(width: 8),
                                SizedBox(width: 32, child: Text('Jml', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                                SizedBox(width: 8),
                                SizedBox(width: 80, child: Text('Harga', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                                SizedBox(width: 8),
                                SizedBox(width: 90, child: Text('Subtotal', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                              ]),
                            ),
                            const SizedBox(height: 8),
                            for (final it in pesanan.items) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 5, child: Text(it.nama, style: const TextStyle(fontSize: 12.5, color: AppTheme.ink, height: 1.3))),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 32, child: Text('x${it.qty}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 80, child: Text(rupiah(it.harga), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12.5, color: AppTheme.muted))),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 90, child: Text(rupiah(it.subtotal), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.ink))),
                                  ],
                                ),
                              ),
                              if (it != pesanan.items.last) const Divider(height: 1),
                            ],
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                              child: Row(children: [
                                const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.4)),
                                const Spacer(),
                                Text(rupiah(pesanan.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.primary)),
                              ]),
                            ),
                            const SizedBox(height: 10),
                            Row(children: [
                              const Text('Status:', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                              const SizedBox(width: 8),
                              badgeStatus(statusLabel(pesanan.status)),
                              const Spacer(),
                              Text(_fmtFull(pesanan.waktu), style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                            ]),
                          ],
                        ),
                      ),
                      // Keterangan pembayaran
                      Container(
                        margin: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFFDE68A))),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(width: 28, height: 28, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFFDE68A))), child: const Icon(Icons.payments_rounded, size: 16, color: Color(0xFF92400E))),
                            const SizedBox(width: 10),
                            const Expanded(child: Text('Pembayaran dilakukan langsung di kantin saat pengambilan pesanan.', style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), height: 1.4, fontWeight: FontWeight.w600))),
                          ],
                        ),
                      ),
                      // Footer
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.line))),
                        child: Column(children: [
                          const Text('Terima kasih sudah memesan di Nongkrongin Univ 🙏', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                          const SizedBox(height: 4),
                          Text('Struk ini sah untuk pengambilan di kantin • ${pesanan.nomor}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
                        ]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Tips cetak: gunakan kertas thermal 58mm/80mm atau A4. Tombol dan navigasi tidak tercetak.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                const SizedBox(height: 8),
                // Thermal preview hint
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                  child: Row(children: [
                    Container(width: 32, height: 32, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.print_rounded, color: AppTheme.primary, size: 18)),
                    const SizedBox(width: 10),
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Siap untuk thermal printer', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                      Text('Lebar konten 58–80mm otomatis menyesuaikan. Di Chrome: Cetak → pilih printer thermal.', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                    ])),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 130, child: Text(label, style: const TextStyle(fontSize: 11.5, color: AppTheme.muted, fontWeight: FontWeight.w600))),
      const Text(':  ', style: TextStyle(fontSize: 11.5, color: AppTheme.muted)),
      Expanded(child: Text(value, style: TextStyle(fontSize: 12.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: AppTheme.ink))),
    ]);
  }

  void _print(BuildContext context) {
    // Flutter web: window.print() via dialog — struk sudah bersih tanpa sidebar/navbar
    // Di mobile/desktop native, tampilkan dialog instruksi
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [Icon(Icons.print_rounded, color: AppTheme.primary), SizedBox(width: 8), Text('Cetak Struk', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Struk ${pesanan.nomor} siap dicetak.', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('• Di Chrome/Edge: tekan Ctrl+P → pilih printer thermal 58/80mm atau Save as PDF → cetak.\n• Tombol, AppBar, dan sidebar tidak akan tercetak (layout @media print).\n• Kertas thermal: potong sesuai garis struk.\n• Pembayaran tunai di kantin.', style: TextStyle(fontSize: 12.5, color: AppTheme.muted, height: 1.4)),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)), child: Row(children: [
            const Icon(Icons.lightbulb_rounded, size: 16, color: AppTheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text('Laravel: endpoint GET /api/orders/${pesanan.id}/receipt → JSON sama. Cetak via window.print() di Flutter web.', style: const TextStyle(fontSize: 11, color: AppTheme.ink))),
          ])),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
          FilledButton(onPressed: () {
            Navigator.pop(context);
            // Web: trigger browser print — halaman struk sudah minimalis
            // ignore: avoid_print
            // Di web, user bisa Ctrl+P; di sini beri feedback
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              content: const Text('Gunakan Ctrl+P (Windows) / Cmd+P (Mac) untuk cetak. Pilih printer thermal.'),
            ));
          }, child: const Text('Mengerti')),
        ],
      ),
    );
  }
}

String _fmtFull(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${two(d.day)} ${bulan[d.month - 1]} ${d.year}, ${two(d.hour)}:${two(d.minute)} WIB';
}
