import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../widgets/app_theme.dart';

/// Menampilkan QR code berisi nomor pesanan untuk di-scan oleh kasir.
void showOrderQr(BuildContext context, {required String nomor, required String customerNama, required String nim}) {
  showDialog(
    context: context,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('QR Pesanan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.ink)),
            const SizedBox(height: 4),
            Text('Tunjukkan QR ini ke kasir untuk diperiksa', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.line),
              ),
              child: QrImageView(
                data: nomor,

                
                size: 200,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Text(nomor, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 0.5, color: AppTheme.primary)),
            const SizedBox(height: 4),
            Text('$customerNama • $nim', style: TextStyle(fontSize: 11.5, color: AppTheme.muted)),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('Tutup'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
