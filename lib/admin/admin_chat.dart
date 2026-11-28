import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../features/chat/chat_sheet.dart';

class AdminChat extends StatefulWidget {
  const AdminChat({super.key});

  @override
  State<AdminChat> createState() => _AdminChatState();
}

class _AdminChatState extends State<AdminChat> {
  @override
  Widget build(BuildContext context) {
    final list = [...AppStore.pesanans]..sort((a, b) => b.waktu.compareTo(a.waktu));
    final myId = AppStore.currentUser?.id ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Chat', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        const Text(
          'Pantau dan balas percakapan antara pembeli dan kasir pada setiap pesanan.',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          emptyState(
            icon: Icons.forum_rounded,
            title: 'Belum ada percakapan',
            subtitle: 'Chat akan muncul setelah ada pesanan dari pembeli.',
          )
        else
          ...list.map((p) => _chatCard(context, p, myId)),
      ],
    );
  }

  Widget _chatCard(BuildContext context, Pesanan p, String myId) {
    final msgs = AppStore.chatFor(p.id);
    final last = msgs.isEmpty ? null : msgs.last;
    final unread = AppStore.unreadFor(p.id, myId);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.nomor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppTheme.ink),
                  ),
                ),
                const SizedBox(width: 8),
                badgeStatus(statusLabel(p.status)),
                if (unread > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppTheme.error, borderRadius: BorderRadius.circular(999)),
                    child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(p.customerNama, style: const TextStyle(fontSize: 12.5, color: AppTheme.muted)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: AppTheme.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      last == null ? 'Belum ada pesan' : '${last.senderNama}: ${last.text}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: last == null ? AppTheme.muted : AppTheme.ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => openChat(context, pesananId: p.id, nomor: p.nomor).then((_) {
                  if (mounted) setState(() {});
                }),
                icon: const Icon(Icons.reply_rounded, size: 18),
                label: const Text('Balas'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
