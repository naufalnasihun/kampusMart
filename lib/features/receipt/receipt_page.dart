import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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
          // Tombol Download PDF
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Download PDF',
              onPressed: _downloadPdf,
              icon: const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.error),
            ),
          ),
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
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header struk
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                        decoration: BoxDecoration(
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
                            Text('Nongkrongin Univ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.ink, letterSpacing: -0.3)),
                            const SizedBox(height: 2),
                            Text('Kantin Kampus • Pesan • Ambil', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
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
                            Text('Identitas Mahasiswa', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.ink)),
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
                            Text('Rincian Pesanan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.ink)),
                            const SizedBox(height: 10),
                            // header tabel
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.line)),
                              child: Row(children: [
                                Expanded(flex: 5, child: Text('Menu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                                const SizedBox(width: 8),
                                SizedBox(width: 32, child: Text('Jml', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                                const SizedBox(width: 8),
                                SizedBox(width: 80, child: Text('Harga', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.muted))),
                                const SizedBox(width: 8),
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
                                    Expanded(flex: 5, child: Text(it.nama, style: TextStyle(fontSize: 12.5, color: AppTheme.ink, height: 1.3))),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 32, child: Text('x${it.qty}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 80, child: Text(rupiah(it.harga), textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, color: AppTheme.muted))),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 90, child: Text(rupiah(it.subtotal), textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.ink))),
                                  ],
                                ),
                              ),
                              if (it != pesanan.items.last) const Divider(height: 1),
                            ],
                            const SizedBox(height: 12),
                            if (pesanan.diskonVoucher > 0 || pesanan.diskonPoin > 0) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  children: [
                                    if (pesanan.diskonVoucher > 0)
                                      Row(children: [
                                        Expanded(child: Text('Diskon Voucher${pesanan.voucherKode != null ? ' (${pesanan.voucherKode})' : ''}', style: TextStyle(fontSize: 12, color: AppTheme.muted))),
                                        Text('-${rupiah(pesanan.diskonVoucher)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.success)),
                                      ]),
                                    if (pesanan.diskonPoin > 0)
                                      Row(children: [
                                        Expanded(child: Text('Diskon Poin (${pesanan.poinDipakai} poin)', style: TextStyle(fontSize: 12, color: AppTheme.muted))),
                                        Text('-${rupiah(pesanan.diskonPoin)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.success)),
                                      ]),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                              child: Row(children: [
                                const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.4)),
                                const Spacer(),
                                Text(rupiah(pesanan.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.primary)),
                              ]),
                            ),
                            const SizedBox(height: 10),
                            Row(children: [
                              Text('Status:', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                              const SizedBox(width: 8),
                              badgeStatus(statusLabel(pesanan.status)),
                              const Spacer(),
                              Text(_fmtFull(pesanan.waktu), style: TextStyle(fontSize: 11, color: AppTheme.muted)),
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
                        decoration: BoxDecoration(border: Border(top: BorderSide(color: AppTheme.line))),
                        child: Column(children: [
                          Text('Terima kasih sudah memesan di Nongkrongin Univ 🙏', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                          const SizedBox(height: 4),
                          Text('Struk ini sah untuk pengambilan di kantin • ${pesanan.nomor}', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                        ]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('Tips cetak: gunakan kertas thermal 58mm/80mm atau A4. Tombol dan navigasi tidak tercetak.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                const SizedBox(height: 8),
                // Thermal preview hint
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                  child: Row(children: [
                    Container(width: 32, height: 32, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.print_rounded, color: AppTheme.primary, size: 18)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Siap untuk thermal printer', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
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
      SizedBox(width: 130, child: Text(label, style: TextStyle(fontSize: 11.5, color: AppTheme.muted, fontWeight: FontWeight.w600))),
      Text(':  ', style: TextStyle(fontSize: 11.5, color: AppTheme.muted)),
      Expanded(child: Text(value, style: TextStyle(fontSize: 12.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: AppTheme.ink))),
    ]);
  }

  /// Generate & download bukti transaksi sebagai PDF.
  Future<void> _downloadPdf() async {
    final p = pesanan;
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('1D4ED8'),
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                child: pw.Row(
                  children: [
                    pw.Icon(pw.IconData(0xe150), size: 28, color: PdfColors.white), // receipt icon
                    pw.SizedBox(width: 12),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Nongkrongin Univ', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                          pw.Text('Kantin Kampus • Pesan • Ambil', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey300)),
                        ],
                      ),
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('BUKTI TRANSAKSI', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.amber)),
                        pw.Text(p.nomor, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),
              // Info pesanan
              pw.Row(
                children: [
                  pw.Expanded(child: _pdfField('Nomor Pesanan', p.nomor, bold: true)),
                  pw.Expanded(child: _pdfField('Tanggal & Waktu', _fmtFull(p.waktu))),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Row(
                children: [
                  pw.Expanded(child: _pdfField('Status', statusLabel(p.status))),
                  pw.Expanded(child: _pdfField('Metode Bayar', p.metodeBayar ?? '-')),
                ],
              ),
              pw.SizedBox(height: 16),
              // Identitas mahasiswa
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: pw.BorderRadius.circular(8)),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Identitas Mahasiswa', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 8),
                    _pdfField('Nama', p.customerNama),
                    pw.SizedBox(height: 4),
                    _pdfField('NIM', p.nim),
                    pw.SizedBox(height: 4),
                    _pdfField('Username/Email', p.username),
                    if (p.kelas != null) ...[pw.SizedBox(height: 4), _pdfField('Kelas', p.kelas!)],
                  ],
                ),
              ),
              pw.SizedBox(height: 16),
              // Tabel item
              pw.Text('Rincian Pesanan', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                columnWidths: {
                  0: const pw.FlexColumnWidth(5),
                  1: const pw.FlexColumnWidth(1.2),
                  2: const pw.FlexColumnWidth(2),
                  3: const pw.FlexColumnWidth(2.5),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _pdfCell('Menu', bold: true),
                      _pdfCell('Jml', bold: true, align: pw.Alignment.center),
                      _pdfCell('Harga', bold: true, align: pw.Alignment.centerRight),
                      _pdfCell('Subtotal', bold: true, align: pw.Alignment.centerRight),
                    ],
                  ),
                  for (final it in p.items)
                    pw.TableRow(
                      children: [
                        _pdfCell(it.nama),
                        _pdfCell('x${it.qty}', align: pw.Alignment.center),
                        _pdfCell(rupiah(it.harga), align: pw.Alignment.centerRight),
                        _pdfCell(rupiah(it.subtotal), align: pw.Alignment.centerRight, bold: true),
                      ],
                    ),
                ],
              ),
              pw.SizedBox(height: 12),
              if (p.diskonVoucher > 0 || p.diskonPoin > 0) ...[
                if (p.diskonVoucher > 0)
                  pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                    pw.Text('Diskon Voucher${p.voucherKode != null ? ' (${p.voucherKode})' : ''}', style: pw.TextStyle(fontSize: 10)),
                    pw.Text('-${rupiah(p.diskonVoucher)}', style: pw.TextStyle(fontSize: 10, color: PdfColors.green700)),
                  ]),
                if (p.diskonPoin > 0)
                  pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                    pw.Text('Diskon Poin (${p.poinDipakai} poin)', style: pw.TextStyle(fontSize: 10)),
                    pw.Text('-${rupiah(p.diskonPoin)}', style: pw.TextStyle(fontSize: 10, color: PdfColors.green700)),
                  ]),
                pw.SizedBox(height: 6),
              ],
              // Total
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(color: PdfColor.fromHex('EFF6FF'), borderRadius: pw.BorderRadius.circular(10)),
                child: pw.Row(
                  children: [
                    pw.Text('TOTAL', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    pw.Spacer(),
                    pw.Text(rupiah(p.total), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('1D4ED8'))),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Text('Pembayaran dilakukan langsung di kantin saat pengambilan pesanan.', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
              pw.Spacer(),
              pw.Divider(),
              pw.SizedBox(height: 8),
              pw.Text('Terima kasih sudah memesan di Nongkrongin Univ', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 10, color: PdfColors.grey500)),
              pw.Text('Struk ini sah untuk pengambilan di kantin • ${p.nomor}', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
            ],
          );
        },
      ),
    );

    final filename = 'struk-${p.nomor.replaceAll('/', '-')}.pdf';
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => doc.save(), name: filename);
  }

  pw.Widget _pdfField(String label, String value, {bool bold = false}) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: 90, child: pw.Text(label, style: pw.TextStyle(fontSize: 10, color: PdfColors.grey500))),
        pw.Text(': ', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey500)),
        pw.Expanded(child: pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))),
      ],
    );
  }

  pw.Widget _pdfCell(String text, {bool bold = false, pw.Alignment? align}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Align(
        alignment: align ?? pw.Alignment.centerLeft,
        child: pw.Text(text, style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ),
    );
  }

  void _print(BuildContext context) {
    // Cetak langsung struk ke printer yang dipilih user (web/mobile/desktop).
    _doPrint();
  }

  /// Generate PDF struk lalu kirim ke printer via dialog cetak sistem.
  Future<void> _doPrint() async {
    final p = pesanan;
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 4 * PdfPageFormat.mm),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(child: pw.Text('NONGKRONGIN UNIV', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))),
              pw.Center(child: pw.Text('Kantin Kampus', style: pw.TextStyle(fontSize: 9))),
              pw.SizedBox(height: 6),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 4),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('No: ${p.nomor}', style: pw.TextStyle(fontSize: 9)),
                pw.Text(_fmtShort(p.waktu), style: pw.TextStyle(fontSize: 9)),
              ]),
              pw.SizedBox(height: 2),
              pw.Text('Pelanggan: ${p.customerNama}', style: pw.TextStyle(fontSize: 9)),
              pw.Text('NIM: ${p.nim}', style: pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 4),
              for (final it in p.items)
                pw.Row(children: [
                  pw.Expanded(child: pw.Text(it.nama, style: pw.TextStyle(fontSize: 9))),
                  pw.Text(' x${it.qty}', style: pw.TextStyle(fontSize: 9)),
                  pw.SizedBox(width: 8),
                  pw.Text(rupiah(it.subtotal), style: pw.TextStyle(fontSize: 9), textAlign: pw.TextAlign.right),
                ]),
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 4),
              if (p.diskonVoucher > 0)
                pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                  pw.Text('Diskon voucher', style: pw.TextStyle(fontSize: 9)),
                  pw.Text('-${rupiah(p.diskonVoucher)}', style: pw.TextStyle(fontSize: 9)),
                ]),
              if (p.diskonPoin > 0)
                pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                  pw.Text('Diskon poin', style: pw.TextStyle(fontSize: 9)),
                  pw.Text('-${rupiah(p.diskonPoin)}', style: pw.TextStyle(fontSize: 9)),
                ]),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('TOTAL', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                pw.Text(rupiah(p.total), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              ]),
              pw.SizedBox(height: 6),
              pw.Center(child: pw.Text(statusLabel(p.status), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
              pw.SizedBox(height: 4),
              pw.Center(child: pw.Text('Metode: ${p.metodeBayar ?? 'Tunai'}', style: pw.TextStyle(fontSize: 8))),
              pw.SizedBox(height: 8),
              pw.Center(child: pw.Text('Terima kasih 🙏', style: pw.TextStyle(fontSize: 9))),
              pw.Center(child: pw.Text('Simpan struk ini untuk pengambilan.', style: pw.TextStyle(fontSize: 8))),
            ],
          );
        },
      ),
    );

    final filename = 'struk-${p.nomor.replaceAll('/', '-')}.pdf';
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => doc.save(), name: filename);
  }
}

String _fmtFull(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${two(d.day)} ${bulan[d.month - 1]} ${d.year}, ${two(d.hour)}:${two(d.minute)} WIB';
}

String _fmtShort(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}
