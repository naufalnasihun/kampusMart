import 'package:flutter/material.dart';
import '../../widgets/app_theme.dart';
import '../../app_store.dart';
import '../../app_models.dart';

class ChatSheet extends StatefulWidget {
  final String pesananId;
  final String nomor;
  const ChatSheet({super.key, required this.pesananId, required this.nomor});
  @override
  State<ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends State<ChatSheet> {
  final ctrl = TextEditingController();
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _jump());
    AppStore.markRead(widget.pesananId, AppStore.currentUser!.id);
    AppStore.joinOrderRoom(widget.pesananId);
    AppStore.chatVersion.addListener(_onChatChanged);
  }

  void _onChatChanged() {
    if (mounted) {
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) => _jump());
    }
  }

  void _jump() {
    if (!scroll.hasClients) return;
    scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
  }

  @override
  void dispose() {
    AppStore.chatVersion.removeListener(_onChatChanged);
    ctrl.dispose();
    scroll.dispose();
    super.dispose();
  }

  bool _sending = false;

  Future<void> send() async {
    final t = ctrl.text.trim();
    if (t.isEmpty || _sending) return;
    setState(() => _sending = true);
    ctrl.clear();
    try {
      await AppStore.sendChat(pesananId: widget.pesananId, text: t);
      if (!mounted) return;
      setState(() {});
      Future.delayed(const Duration(milliseconds: 80), _jump);
    } catch (e) {
      if (!mounted) return;
      ctrl.text = t;
      final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(raw.isEmpty ? 'Gagal mengirim pesan.' : raw)),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String quick(String s) => s;

  @override
  Widget build(BuildContext context) {
    final meId = AppStore.currentUser!.id;
    final msgs = AppStore.chatFor(widget.pesananId);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // handle + header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  children: [
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.line, borderRadius: BorderRadius.circular(999))),
                    const SizedBox(height: 12),
                    Row(children: [
                      Container(width: 36, height: 36, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.chat_bubble_rounded, color: AppTheme.primary, size: 18)),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Chat Pesanan ${widget.nomor}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppTheme.ink)),
                        Text('Pembeli ↔ Kasir — tanya ketersediaan, catatan', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                      ])),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                    ]),
                    const Divider(height: 16),
                  ],
                ),
              ),
              // quick chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  for (final q in ['Kak, masih tersedia?', 'Tanpa es ya', 'Pedas sedang', 'Mau ambil jam 12:00', 'Terima kasih 🙏'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 12)),
                        side: BorderSide(color: AppTheme.line),
                        backgroundColor: AppTheme.surface,
                        onPressed: () { ctrl.text = q; send(); },
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              // messages
              Flexible(
                child: msgs.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 56, height: 56, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.forum_rounded, color: AppTheme.primary)),
                          const SizedBox(height: 10),
                          Text('Belum ada chat', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ink)),
                          const SizedBox(height: 4),
                          Text('Tanya ketersediaan bahan, request tanpa cabe, atau jam ambil.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12.5)),
                        ]),
                      )
                    : ListView.builder(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        itemCount: msgs.length,
                        itemBuilder: (_, i) {
                          final m = msgs[i];
                          final mine = m.senderId == meId;
                          return Align(
                            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.74),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                                decoration: BoxDecoration(
                                  color: mine ? AppTheme.primary : AppTheme.surface,
                                  borderRadius: BorderRadius.circular(14).copyWith(
                                    bottomRight: mine ? const Radius.circular(4) : null,
                                    bottomLeft: !mine ? const Radius.circular(4) : null,
                                  ),
                                  border: Border.all(color: mine ? AppTheme.primary : AppTheme.line),
                                ),
                                child: Column(
                                  crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                  children: [
                                    Row(mainAxisSize: MainAxisSize.min, children: [
                                      Flexible(child: Text(m.senderNama, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: mine ? Colors.white.withValues(alpha: 0.9) : AppTheme.muted), overflow: TextOverflow.ellipsis)),
                                      const SizedBox(width: 6),
                                      Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: mine? Colors.white.withValues(alpha:0.18): AppTheme.primarySoft, borderRadius: BorderRadius.circular(999)), child: Text(m.senderRole==UserRole.kasir?'Kasir':'Pembeli', style: TextStyle(fontSize:10, fontWeight: FontWeight.w800, color: mine? Colors.white: AppTheme.primary))),
                                    ]),
                                    const SizedBox(height: 4),
                                    Text(m.text, style: TextStyle(fontSize: 13, height: 1.35, color: mine ? Colors.white : AppTheme.ink)),
                                    const SizedBox(height: 4),
                                    Text(_fmt(m.waktu), style: TextStyle(fontSize: 10, color: mine ? Colors.white.withValues(alpha:0.85) : AppTheme.muted)),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              // input
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: BoxDecoration(color: AppTheme.surface, border: Border(top: BorderSide(color: AppTheme.line))),
                child: Row(children: [
                  Expanded(child: TextField(
                    controller: ctrl,
                    textInputAction: TextInputAction.send,
                    minLines: 1, maxLines: 4,
                    decoration: InputDecoration(hintText: 'Tulis pesan...', contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: AppTheme.line))),
                    onSubmitted: (_) => send(),
                  )),
                  const SizedBox(width: 8),
                  SizedBox(width: 44, height: 44, child: FilledButton(onPressed: send, style: FilledButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))), child: const Icon(Icons.send_rounded, size: 18))),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(DateTime d) {
    final h = d.hour.toString().padLeft(2,'0'), m = d.minute.toString().padLeft(2,'0');
    return '$h:$m • ${d.day}/${d.month}';
  }
}

Future<void> openChat(BuildContext context, {required String pesananId, required String nomor}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => ChatSheet(pesananId: pesananId, nomor: nomor),
  ).then((_) {
    AppStore.markRead(pesananId, AppStore.currentUser!.id);
  });
}
