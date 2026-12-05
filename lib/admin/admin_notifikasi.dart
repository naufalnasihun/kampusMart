import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

class AdminNotifikasi extends StatelessWidget {
  const AdminNotifikasi({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <_NotifItem>[];

    for (final p in AppStore.pesanans) {
      if (p.status == OrderStatus.menunggu) {
        items.add(_NotifItem(
          icon: Icons.hourglass_top_rounded,
          color: AppTheme.warning,
          title: 'Pesanan baru menunggu diproses',
          subtitle: '${p.nomor} • ${p.customerNama}',
          waktu: p.waktu,
        ));
      }
      if (p.status == OrderStatus.siapDiambil) {
        items.add(_NotifItem(
          icon: Icons.room_service_rounded,
          color: AppTheme.success,
          title: 'Pesanan siap diambil',
          subtitle: '${p.nomor} • ${p.customerNama}',
          waktu: p.waktu,
        ));
      }
    }

    for (final m in AppStore.menus) {
      if (m.stok <= 5) {
        items.add(_NotifItem(
          icon: Icons.inventory_2_rounded,
          color: m.stok == 0 ? AppTheme.error : AppTheme.warning,
          title: 'Stok menipis: ${m.nama}',
          subtitle: m.stok == 0 ? 'Stok habis' : 'Sisa stok: ${m.stok}',
          waktu: DateTime.now(),
        ));
      }
    }

    items.sort((a, b) => b.waktu.compareTo(a.waktu));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Notifikasi', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          'Pemberitahuan pesanan dan kondisi stok yang perlu ditindaklanjuti.',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          emptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Tidak ada notifikasi',
            subtitle: 'Semua pesanan dan stok dalam kondisi aman.',
          )
        else
          ...items.map((n) => _notifTile(n)),
      ],
    );
  }

  Widget _notifTile(_NotifItem n) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: n.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(n.icon, color: n.color, size: 20),
        ),
        title: Text(n.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppTheme.ink)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(n.subtitle, style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        ),
        trailing: Text(_fmt(n.waktu), style: TextStyle(fontSize: 11, color: AppTheme.muted)),
      ),
    );
  }

  String _fmt(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final mi = d.minute.toString().padLeft(2, '0');
    return '$dd/$mm $hh:$mi';
  }
}

class _NotifItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final DateTime waktu;
  const _NotifItem({required this.icon, required this.color, required this.title, required this.subtitle, required this.waktu});
}

/// Bottom sheet yang menampilkan notifikasi in-app dari [AppStore]
/// (perubahan status pesanan, pesanan baru, dll.) untuk admin/kasir.
class AdminNotifikasiSheet extends StatelessWidget {
  const AdminNotifikasiSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final me = AppStore.currentUser;
    final notifs = me == null ? <Map<String, dynamic>>[] : AppStore.notificationsFor(me.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Notifikasi', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 4),
          Text(
            'Pemberitahuan pesanan baru dan perubahan status.',
            style: TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const SizedBox(height: 12),
          if (notifs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: emptyState(
                icon: Icons.notifications_none_rounded,
                title: 'Tidak ada notifikasi',
                subtitle: 'Notifikasi pesanan baru akan muncul di sini.',
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: notifs.length,
                itemBuilder: (ctx, i) {
                  final n = notifs[i];
                  final waktu = DateTime.tryParse(n['waktu']?.toString() ?? '');
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 2),
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.notifications_none_rounded, color: AppTheme.primary, size: 18),
                    ),
                    title: Text(
                      n['title']?.toString() ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      n['body']?.toString() ?? '',
                      style: TextStyle(fontSize: 12, color: AppTheme.muted),
                    ),
                    trailing: waktu != null
                        ? Text(
                            '${waktu.day.toString().padLeft(2, '0')}/${waktu.month.toString().padLeft(2, '0')} ${waktu.hour.toString().padLeft(2, '0')}:${waktu.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(fontSize: 10, color: AppTheme.muted),
                          )
                        : null,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
