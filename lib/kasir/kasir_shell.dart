import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/nongkrongin_app_bar.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';
import '../login_page.dart';
import '../services/auth_service.dart';
import '../features/chat/chat_sheet.dart';
import '../features/orders/order_detail_page.dart';
import '../features/receipt/receipt_page.dart';
import '../features/scanner/qr_scanner_page.dart';

class KasirShell extends StatefulWidget {
  const KasirShell({super.key});
  @override
  State<KasirShell> createState() => _KasirShellState();
}

class _KasirShellState extends State<KasirShell> {
  OrderStatus? filter;
  String q = '';
  int nav = 0; // 0 pesanan, 1 chat, 2 menu, 3 profil
  bool collapsed = false;

  List<Pesanan> get list {
    var l = [...AppStore.pesanans]..sort((a,b)=>b.waktu.compareTo(a.waktu));
    if (filter!=null) l=l.where((p)=>p.status==filter).toList();
    if (q.isNotEmpty) {
      final s=q.toLowerCase();
      l=l.where((p)=> p.nomor.toLowerCase().contains(s) || p.customerNama.toLowerCase().contains(s) || p.nim.toLowerCase().contains(s) || p.username.toLowerCase().contains(s) || p.items.any((e)=>e.nama.toLowerCase().contains(s))).toList();
    }
    return l;
  }

  int get unreadAll {
    final me=AppStore.currentUser!.id;
    return AppStore.chats.where((c)=> c.senderId!=me && !c.readByReceiver).length;
  }

  Future<void> updateStatus(Pesanan p, OrderStatus next) async {
    final order = [
      OrderStatus.verifikasi,
      OrderStatus.menunggu,
      OrderStatus.diproses,
      OrderStatus.siapDiambil,
      OrderStatus.selesai
    ];
    final cur = order.indexOf(p.status), nxt = order.indexOf(next);
    if (nxt <= cur) {
      showError(context, 'Status tidak valid.');
      return;
    }
    if (nxt != cur + 1) {
      showError(context, 'Harus berurutan: ${statusLabel(order[cur + 1])} dulu.');
      return;
    }
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('Ubah ke ${statusLabel(next)}?',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            content: Text('Pesanan ${p.nomor}\n${p.customerNama} • ${p.nim} • ${p.username}'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ya, ubah'))
            ]));
    if (ok != true || !mounted) return;
    try {
      await AppStore.updatePesananStatus(p.id, next);
      if (!mounted) return;
      setState(() {});
      showSuccess(context, '${p.nomor} → ${statusLabel(next)}');
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
      showError(context, raw.isEmpty ? 'Gagal mengubah status.' : raw);
    }
  }

  Future<void> logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  void _scanQr() async {
    final code = await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const QrScannerPage()));
    if (!mounted || code == null) return;
    try {
      final p = AppStore.pesanans.firstWhere((x) => x.nomor == code);
      if (p.status == OrderStatus.siapDiambil) {
        await updateStatus(p, OrderStatus.selesai);
      } else {
        showInfo(context, 'Status ${p.nomor}: ${statusLabel(p.status)}. Gunakan scan hanya untuk pengambilan (Selesai).');
      }
    } catch (_) {
      if (!mounted) return;
      showError(context, 'Pesanan tidak ditemukan: $code');
    }
  }

  @override
  Widget build(BuildContext context) {
    final verifikasi = AppStore.pesanans.where((e) => e.status == OrderStatus.verifikasi).length;
    final menunggu = AppStore.pesanans.where((e) => e.status == OrderStatus.menunggu).length;
    final diproses = AppStore.pesanans.where((e) => e.status == OrderStatus.diproses).length;
    final siap = AppStore.pesanans.where((e) => e.status == OrderStatus.siapDiambil).length;
    final selesai = AppStore.pesanans.where((e) => e.status == OrderStatus.selesai).length;
    final isWide = MediaQuery.of(context).size.width > 900;
    final titles = ['Pesanan', 'Chat', 'Menu', 'Profil'];

    Widget content;
    switch (nav) {
      case 1:
        content = _chatPage();
        break;
      case 2:
        content = _menuKasirPage();
        break;
      case 3:
        content = _profilPage();
        break;
      default:
        content = _pesananPage(verifikasi, menunggu, diproses, siap, selesai);
    }

    final rail=NavigationRail(
      selectedIndex: nav,
      onDestinationSelected: (i)=> setState(()=> nav=i),
      extended: !collapsed,
      backgroundColor: AppTheme.surface,
      destinations:[
        const NavigationRailDestination(icon: Icon(Icons.receipt_long_rounded), label: Text('Pesanan')),
        NavigationRailDestination(icon: Badge(label: Text('$unreadAll'), isLabelVisible: unreadAll>0, child: const Icon(Icons.chat_bubble_rounded)), label: const Text('Chat')),
        const NavigationRailDestination(icon: Icon(Icons.restaurant_menu_rounded), label: Text('Menu')),
        const NavigationRailDestination(icon: Icon(Icons.person_rounded), label: Text('Profil')),
      ],
    );

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: NongkronginAppBar(
        title: titles[nav],
        role: 'Kasir',
        roleIcon: Icons.point_of_sale_rounded,
        showMenuButton: true,
        actions: [
          IconButton(onPressed: _scanQr, icon: const Icon(Icons.qr_code_scanner_rounded), tooltip: 'Scan QR Pesanan'),
          if(unreadAll>0) IconButton(onPressed: ()=> setState(()=> nav=1), icon: Badge(label: Text('$unreadAll'), child: const Icon(Icons.chat_bubble_outline_rounded))),
          IconButton(onPressed: logout, icon: const Icon(Icons.logout_rounded)),
        ],
      ),
      drawer: Drawer(
        child: ListView(padding: EdgeInsets.zero, children:[
          DrawerHeader(decoration: const BoxDecoration(color: AppTheme.primary), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
            Container(width:44,height:44, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.point_of_sale_rounded, color: AppTheme.primary)),
            const SizedBox(height:10), Text(AppStore.currentUser?.nama??'Kasir', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize:16)), Text(AppStore.currentUser?.email??'', style: TextStyle(color: Colors.white.withValues(alpha:0.9), fontSize:12)),
          ])),
          for(int i=0;i<titles.length;i++) ListTile(selected: nav==i, leading: Icon([Icons.receipt_long_rounded, Icons.chat_bubble_rounded, Icons.restaurant_menu_rounded, Icons.person_rounded][i]), title: Text(titles[i]), trailing: i==1 && unreadAll>0? Container(padding: const EdgeInsets.symmetric(horizontal:7,vertical:3), decoration: BoxDecoration(color: AppTheme.error, borderRadius: BorderRadius.circular(999)), child: Text('$unreadAll', style: const TextStyle(color: Colors.white, fontSize:11, fontWeight: FontWeight.w800))): null, onTap: (){ setState(()=> nav=i); Navigator.pop(context);}),
          const Divider(), ListTile(leading: const Icon(Icons.logout_rounded), title: const Text('Keluar'), onTap: logout),
        ]),
      ),
      body: Row(children:[
        if(isWide) Container(decoration: BoxDecoration(color: AppTheme.surface, border: Border(right: BorderSide(color: AppTheme.line))), child: Column(children:[
          Expanded(child: rail),
          const Divider(height:1),
          Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: collapsed?56:200, child: collapsed ? IconButton(onPressed: logout, tooltip: 'Keluar', icon: const Icon(Icons.logout_rounded, size:18)) : OutlinedButton.icon(onPressed: logout, icon: const Icon(Icons.logout_rounded, size:18), label: const Text('Keluar')))),
        ])),
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth:1100), child: content)))),
      ]),
      bottomNavigationBar: isWide? null : BottomNavigationBar(
        backgroundColor: AppTheme.surface,
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: AppTheme.muted,
        type: BottomNavigationBarType.fixed,
        currentIndex: nav,
        onTap: (i)=> setState(()=> nav=i),
        items:[
          const BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label:'Pesanan'),
          BottomNavigationBarItem(icon: Badge(label: Text('$unreadAll'), isLabelVisible: unreadAll>0, child: const Icon(Icons.chat_bubble_rounded)), label:'Chat'),
          const BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu_rounded), label:'Menu'),
          const BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label:'Profil'),
        ],
      ),
    );
  }

  Widget _pesananPage(int verifikasi, int menunggu, int diproses, int siap, int selesai) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 5 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            _kStat(
                icon: Icons.payments_rounded,
                color: AppTheme.error,
                label: 'Verifikasi',
                value: '$verifikasi'),
            _kStat(
                icon: Icons.hourglass_top_rounded,
                color: const Color(0xFFF59E0B),
                label: 'Menunggu',
                value: '$menunggu'),
            _kStat(
                icon: Icons.soup_kitchen_rounded,
                color: AppTheme.primary,
                label: 'Diproses',
                value: '$diproses'),
            _kStat(
                icon: Icons.store_rounded,
                color: AppTheme.success,
                label: 'Siap Diambil',
                value: '$siap'),
            _kStat(
                icon: Icons.check_circle_rounded,
                color: AppTheme.muted,
                label: 'Selesai',
                value: '$selesai'),
          ]),
      const SizedBox(height: 12),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Pesanan Masuk', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(width: 4),
                      SizedBox(
                          width: 300,
                          child: TextField(
                              decoration: const InputDecoration(
                                  hintText: 'Cari nomor / nama / NIM / username',
                                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                              onChanged: (v) => setState(() => q = v))),
                    ]),
                const SizedBox(height: 10),
                Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Filter:', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                      ChoiceChip(
                          label: const Text('Semua'),
                          selected: filter == null,
                          onSelected: (_) => setState(() => filter = null)),
                      for (final s in OrderStatus.values)
                        ChoiceChip(
                            label: Text(statusLabel(s)),
                            selected: filter == s,
                            onSelected: (_) => setState(() => filter = s)),
                    ]),
                const SizedBox(height: 4),
                Text(
                    'Admin & Kasir melihat nama, NIM, username jelas. Ubah status bertahap: Verifikasi → Menunggu → Diproses → Siap Diambil → Selesai.',
                    style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                const SizedBox(height: 12),
                if (list.isEmpty)
                  emptyState(
                      icon: Icons.receipt_long_rounded,
                      title: 'Tidak ada pesanan',
                      subtitle: 'Ubah pencarian atau filter.')
                else
                  for (int i = 0; i < list.length; i++) ...[
                    _tile(list[i]),
                    if (i != list.length - 1) const Divider(height: 20)
                  ],
              ]))),
    ]);
  }

  Widget _chatPage(){
    final all=[...AppStore.pesanans]..sort((a,b)=> b.waktu.compareTo(a.waktu));
    final me=AppStore.currentUser!.id;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children:[
      const Text('Chat Pembeli', style: TextStyle(fontWeight: FontWeight.w900, fontSize:18)), const SizedBox(height:4), Text('Balas chat per pesanan — informasikan ketersediaan bahan, estimasi, atau request.', style: TextStyle(fontSize:12, color: AppTheme.muted)),
      const SizedBox(height:12),
      if(all.isEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: emptyState(icon: Icons.chat_bubble_rounded, title:'Belum ada pesanan', subtitle:'Chat muncul setelah ada pesanan.')))
      else for(final p in all) Card(
        child: InkWell(
          onTap: ()=> openChat(context, pesananId: p.id, nomor: p.nomor).then((_)=> setState((){})),
          borderRadius: BorderRadius.circular(16),
          child: Padding(padding: const EdgeInsets.all(14), child: Row(children:[
            Container(width:40,height:40, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.forum_rounded, color: AppTheme.primary, size:18)),
            const SizedBox(width:12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
              Row(children:[Text(p.nomor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize:13)), const SizedBox(width:8), badgeStatus(statusLabel(p.status))]),
              Text('${p.customerNama} • ${p.nim} • ${p.username}', maxLines:1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize:11, color: AppTheme.muted)),
              Builder(builder:(_){
                final last=AppStore.chatFor(p.id).isEmpty? null : AppStore.chatFor(p.id).last;
                return Text(last==null? p.items.map((e)=>'${e.nama} x${e.qty}').join(', ') : '${last.senderNama}: ${last.text}', maxLines:1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize:12, color: AppTheme.muted));
              }),
            ])),
            const SizedBox(width:8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children:[
              Builder(builder:(_){
                final u=AppStore.unreadFor(p.id, me);
                return u>0? Container(padding: const EdgeInsets.symmetric(horizontal:7,vertical:3), decoration: BoxDecoration(color: AppTheme.error, borderRadius: BorderRadius.circular(999)), child: Text('$u baru', style: const TextStyle(color: Colors.white, fontSize:11, fontWeight: FontWeight.w800))): Icon(Icons.chevron_right_rounded, color: AppTheme.muted);
              }),
              const SizedBox(height:4),
              FilledButton(onPressed: ()=> openChat(context, pesananId: p.id, nomor: p.nomor).then((_)=> setState((){})), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal:10, vertical:8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap), child: const Text('Balas', style: TextStyle(fontSize:12))),
            ]),
          ])),
        ),
      ),
    ]);
  }

  Widget _menuKasirPage(){
    return StatefulBuilder(builder: (context,setLocal){
      final filtered=AppStore.menus;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children:[
        const Text('Menu Kantin', style: TextStyle(fontWeight: FontWeight.w900, fontSize:18)), const SizedBox(height:4), Text('Lihat ketersediaan — ubah status tersedia/habis cepat untuk informasikan pembeli via chat.', style: TextStyle(fontSize:12, color: AppTheme.muted)),
        const SizedBox(height:12),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children:[
          for(final m in filtered) Padding(
            padding: const EdgeInsets.only(bottom:10),
            child: Row(children:[
              Container(width:44,height:44, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)), child: Icon(m.kategori=='Minuman'? Icons.local_cafe_rounded : m.kategori=='Snack'? Icons.cookie_rounded : Icons.restaurant_rounded, color: AppTheme.primary)),
              const SizedBox(width:10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text(m.nama, style: const TextStyle(fontWeight: FontWeight.w700, fontSize:13), maxLines:1, overflow: TextOverflow.ellipsis), Text('${m.kategori} • ${rupiah(m.harga)}', style: TextStyle(fontSize:12, color: AppTheme.muted))])),
              Switch(value: m.tersedia, activeThumbColor: AppTheme.primary, onChanged: (v){ setState(()=> m.tersedia=v); setLocal(()=> {}); showSuccess(context, '${m.nama} → ${v?'Tersedia':'Habis'}'); }),
            ]),
          ),
        ]))),
      ]);
    });
  }

  Widget _profilPage(){
    final u=AppStore.currentUser!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children:[
      const Text('Profil Kasir', style: TextStyle(fontWeight: FontWeight.w900, fontSize:18)), const SizedBox(height:12),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        Row(children:[
          CircleAvatar(radius:28, backgroundColor: AppTheme.primary, child: Text(u.nama.isNotEmpty?u.nama[0].toUpperCase():'?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize:20))),
          const SizedBox(width:12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text(u.nama, style: const TextStyle(fontWeight: FontWeight.w900, fontSize:16)), Text(u.email, style: TextStyle(color: AppTheme.muted, fontSize:13)), Text('${u.identitas} • Kasir', style: TextStyle(color: AppTheme.muted, fontSize:12))])),
          badgeRole('Kasir'),
        ]),
        const SizedBox(height:14),
        Container(padding: const EdgeInsets.symmetric(horizontal:12,vertical:10), decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)), child: Row(children:[Icon(Icons.info_outline_rounded, size:18, color: AppTheme.muted), const SizedBox(width:8), Expanded(child: Text('Kasir hanya kelola pesanan & chat. Manajemen pengguna/menu khusus Admin.', style: TextStyle(fontSize:12, color: AppTheme.muted, height:1.3)))])),
        const SizedBox(height:12),
        Row(children:[Expanded(child: OutlinedButton.icon(onPressed: ()=> showInfo(context,'Ganti password via API'), icon: const Icon(Icons.lock_reset_rounded, size:18), label: const Text('Ganti Password'))), const SizedBox(width:10), Expanded(child: FilledButton.icon(onPressed: logout, icon: const Icon(Icons.logout_rounded, size:18), label: const Text('Keluar'), style: FilledButton.styleFrom(backgroundColor: AppTheme.error)))]),
      ]))),
    ]);
  }

  Widget _tile(Pesanan p) {
    final me = AppStore.currentUser!.id;
    final unread = AppStore.unreadFor(p.id, me);
    final canVerif = p.status == OrderStatus.verifikasi;
    final can1 = p.status == OrderStatus.menunggu;
    final can2 = p.status == OrderStatus.diproses;
    final can3 = p.status == OrderStatus.siapDiambil;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
            width: 40,
            height: 40,
            decoration:
                BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.receipt_rounded, color: AppTheme.primary, size: 18)),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(p.nomor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            badgeStatus(statusLabel(p.status)),
            if (unread > 0)
              Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: AppTheme.error, borderRadius: BorderRadius.circular(999)),
                  child: Text('$unread chat',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)))
          ]),
          Text(
              '${p.customerNama} • ${p.nim} • ${p.username} • ${_fmt(p.waktu)} • ${rupiah(p.total)}',
              style: TextStyle(fontSize: 11, color: AppTheme.muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Text(p.items.map((e) => '${e.nama} x${e.qty} ${rupiah(e.harga)}→${rupiah(e.subtotal)}').join(', '),
              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: AppTheme.muted)),
        ])),
      ]),
      const SizedBox(height: 6),
      Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: AppTheme.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
          child: Column(children: [
            for (final it in p.items)
              Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(children: [
                    Expanded(
                        child: Text(it.nama,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600))),
                    Text('x${it.qty}', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                    const SizedBox(width: 6),
                    SizedBox(
                        width: 70,
                        child: Text(rupiah(it.harga),
                            textAlign: TextAlign.right,
                            style: TextStyle(fontSize: 11, color: AppTheme.muted))),
                    const SizedBox(width: 6),
                    SizedBox(
                        width: 80,
                        child: Text(rupiah(it.subtotal),
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)))
                  ])),
            const Divider(height: 8),
            Row(children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
              const Spacer(),
              Text(rupiah(p.total),
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 12, color: AppTheme.primary))
            ]),
          ])),
      const SizedBox(height: 8),
      Row(
          children: List.generate(5, (i) {
        final steps = [
          OrderStatus.verifikasi,
          OrderStatus.menunggu,
          OrderStatus.diproses,
          OrderStatus.siapDiambil,
          OrderStatus.selesai
        ];
        final cur = steps.indexOf(p.status);
        final done = i <= cur;
        return Expanded(
            child: Row(children: [
          Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                  color: done ? AppTheme.primary : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: done ? AppTheme.primary : AppTheme.line)),
              child: Icon(done ? Icons.check_rounded : Icons.circle_rounded,
                  size: 10, color: done ? Colors.white : AppTheme.line)),
          if (i != 4)
            Expanded(child: Container(height: 2, color: i < cur ? AppTheme.primary : AppTheme.line))
        ]));
      })),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => OrderDetailPage(pesanan: p))),
            icon: const Icon(Icons.visibility_rounded, size: 16),
            label: const Text('Detail', style: TextStyle(fontSize: 12))),
        FilledButton.icon(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => ReceiptPage(pesanan: p))),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.ink),
            icon: const Icon(Icons.print_rounded, size: 16),
            label: const Text('Struk', style: TextStyle(fontSize: 12))),
        OutlinedButton.icon(
            onPressed: () => openChat(context, pesananId: p.id, nomor: p.nomor)
                .then((_) => setState(() {})),
            icon: Badge(
                label: Text('$unread'),
                isLabelVisible: unread > 0,
                child: const Icon(Icons.chat_bubble_rounded, size: 16)),
            label: Text(unread > 0 ? 'Chat ($unread)' : 'Chat',
                style: const TextStyle(fontSize: 12))),
        if (canVerif)
          FilledButton(
              onPressed: () => updateStatus(p, OrderStatus.menunggu),
              style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
              child: const Text('✓ Verifikasi Bayar', style: TextStyle(fontSize: 12))),
        if (can1)
          FilledButton(
              onPressed: () => updateStatus(p, OrderStatus.diproses),
              child: const Text('→ Diproses', style: TextStyle(fontSize: 12))),
        if (can2)
          FilledButton(
              onPressed: () => updateStatus(p, OrderStatus.siapDiambil),
              style: FilledButton.styleFrom(backgroundColor: AppTheme.success),
              child: const Text('→ Siap Diambil', style: TextStyle(fontSize: 12))),
        if (can3)
          FilledButton(
              onPressed: () => updateStatus(p, OrderStatus.selesai),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF334155)),
              child: const Text('✓ Selesai', style: TextStyle(fontSize: 12))),
        if (p.status == OrderStatus.selesai)
          const Chip(label: Text('Selesai', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
      ]),
    ]);
  }
}
Widget _kStat({required IconData icon, required Color color, required String label, required String value}){
  return Card(child: Padding(padding: const EdgeInsets.all(14), child: Row(children:[Container(width:40,height:40, decoration: BoxDecoration(color: color.withValues(alpha:0.14), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size:20)), const SizedBox(width:12), Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize:18, color: AppTheme.ink)), Text(label, style: TextStyle(fontSize:12, color: AppTheme.muted, fontWeight: FontWeight.w600))])])));
}
String _fmt(DateTime d)=> '${d.day}/${d.month} ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
