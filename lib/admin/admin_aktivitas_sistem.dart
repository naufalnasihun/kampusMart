import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

class AdminAktivitasSistem extends StatelessWidget {
  const AdminAktivitasSistem({super.key});

  @override
  Widget build(BuildContext context) {
    final list = [...AppStore.pesanans]..sort((a, b) => b.waktu.compareTo(a.waktu));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Aktivitas Sistem', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        const Text(
          'Catatan aktivitas pesanan terbaru pada sistem kantin.',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          emptyState(
            icon: Icons.event_note_rounded,
            title: 'Belum ada aktivitas',
            subtitle: 'Aktivitas akan tercatat seiring pesanan dibuat.',
          )
        else
          ...List.generate(list.length, (i) => _timelineRow(list[i], i == list.length - 1)),
      ],
    );
  }

  Widget _timelineRow(Pesanan p, bool isLast) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: const Icon(Icons.receipt_long_rounded, size: 16, color: AppTheme.primary),
                ),
                if (!isLast) Expanded(child: Container(width: 2, color: AppTheme.line)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Pesanan ${p.nomor} dibuat oleh ${p.customerNama}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink),
                            ),
                          ),
                          const SizedBox(width: 8),
                          badgeStatus(statusLabel(p.status)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded, size: 13, color: AppTheme.muted),
                          const SizedBox(width: 5),
                          Text(_fmt(p.waktu), style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    final hh = d.hour.toString().padLeft(2, '0');
    final mi = d.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy $hh:$mi';
  }
}
