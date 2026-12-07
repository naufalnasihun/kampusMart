import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

/// Halaman manajemen voucher & diskon untuk admin.
class AdminVoucher extends StatefulWidget {
  const AdminVoucher({super.key});

  @override
  State<AdminVoucher> createState() => _AdminVoucherState();
}

class _AdminVoucherState extends State<AdminVoucher> {
  String _q = '';

  List<Voucher> get _filtered {
    final q = _q.toLowerCase();
    return AppStore.vouchers.where((v) {
      if (q.isEmpty) return true;
      return v.kode.toLowerCase().contains(q) || v.nama.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => b.aktif ? 1 : -1);
  }

  void _openForm({Voucher? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _VoucherForm(existing: existing, onSaved: () => setState(() {})),
      ),
    );
  }

  void _delete(Voucher v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Voucher'),
        content: Text('Yakin hapus voucher "${v.nama}" (${v.kode})?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppTheme.error), onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await AppStore.deleteVoucher(v.id);
        if (!mounted) return;
        setState(() {});
      } catch (e) {
        if (!mounted) return;
        final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
        showError(context, raw.isEmpty ? 'Gagal menghapus voucher.' : raw);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final aktif = AppStore.vouchers.where((v) => v.aktif).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Voucher & Diskon', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20))),
            FilledButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Voucher'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('Kelola kode voucher diskon untuk customer. $aktif voucher aktif.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(hintText: 'Cari kode/nama voucher...', prefixIcon: Icon(Icons.search_rounded), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
          onChanged: (v) => setState(() => _q = v),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          emptyState(icon: Icons.local_offer_rounded, title: 'Belum ada voucher', subtitle: 'Tambahkan voucher pertama untuk customer.')
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: list.map(_voucherCard).toList(),
          ),
      ],
    );
  }

  Widget _voucherCard(Voucher v) {
    final isExpired = v.berlakuHingga != null && v.berlakuHingga!.isBefore(DateTime.now());
    return SizedBox(
      width: 320,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(8)),
                    child: Text(v.kode, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppTheme.primary, letterSpacing: 0.5)),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (v.aktif && !isExpired) ? AppTheme.success.withValues(alpha: 0.12) : AppTheme.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isExpired ? 'Kadaluarsa' : (v.aktif ? 'Aktif' : 'Nonaktif'),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: (v.aktif && !isExpired) ? AppTheme.success : AppTheme.error),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(v.nama, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              Text(
                v.diskonNominal != null && v.diskonNominal! > 0
                    ? 'Potongan ${rupiah(v.diskonNominal!)}'
                    : 'Diskon ${v.diskonPersen}%',
                style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.w800, fontSize: 13),
              ),
              if (v.minBelanja > 0) ...[
                const SizedBox(height: 4),
                Text('Min. belanja ${rupiah(v.minBelanja)}', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
              ],
              if (v.berlakuHingga != null) ...[
                const SizedBox(height: 4),
                Text('Berlaku sampai ${_fmt(v.berlakuHingga!)}', style: TextStyle(fontSize: 11, color: isExpired ? AppTheme.error : AppTheme.muted)),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openForm(existing: v),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _delete(v),
                    icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.error),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _fmt(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  const b = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${two(d.day)} ${b[d.month - 1]} ${d.year}';
}

class _VoucherForm extends StatefulWidget {
  final Voucher? existing;
  final VoidCallback onSaved;
  const _VoucherForm({this.existing, required this.onSaved});

  @override
  State<_VoucherForm> createState() => _VoucherFormState();
}

class _VoucherFormState extends State<_VoucherForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController kodeC, namaC, diskonPersenC, diskonNominalC, minBelanjaC;
  bool aktif = true;
  bool pakaiNominal = false;
  bool _saving = false;
  DateTime? berlakuHingga;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    kodeC = TextEditingController(text: e?.kode ?? '');
    namaC = TextEditingController(text: e?.nama ?? '');
    diskonPersenC = TextEditingController(text: e != null ? e.diskonPersen.toString() : '10');
    diskonNominalC = TextEditingController(text: e?.diskonNominal?.toString() ?? '');
    minBelanjaC = TextEditingController(text: e != null ? e.minBelanja.toString() : '0');
    aktif = e?.aktif ?? true;
    pakaiNominal = e?.diskonNominal != null && (e?.diskonNominal ?? 0) > 0;
    berlakuHingga = e?.berlakuHingga;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: berlakuHingga ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => berlakuHingga = picked);
  }

  Future<void> save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final v = Voucher(
      id: widget.existing?.id ?? 'v${DateTime.now().millisecondsSinceEpoch}',
      kode: kodeC.text.trim().toUpperCase(),
      nama: namaC.text.trim(),
      diskonPersen: pakaiNominal ? 0 : (int.tryParse(diskonPersenC.text.trim()) ?? 0),
      diskonNominal: pakaiNominal ? (int.tryParse(diskonNominalC.text.trim()) ?? 0) : null,
      minBelanja: int.tryParse(minBelanjaC.text.trim()) ?? 0,
      aktif: aktif,
      berlakuHingga: berlakuHingga,
    );
    setState(() => _saving = true);
    try {
      await AppStore.saveVoucher(v);
      if (!mounted) return;
      widget.onSaved();
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
      showError(context, raw.isEmpty ? 'Gagal menyimpan voucher.' : raw);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Form Voucher', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 16),
            TextFormField(
              controller: kodeC,
              decoration: const InputDecoration(labelText: 'Kode Voucher', hintText: 'contoh: DISKON10'),
              textCapitalization: TextCapitalization.characters,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Kode wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: namaC,
              decoration: const InputDecoration(labelText: 'Nama Voucher', hintText: 'contoh: Diskon Pembukaan'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Gunakan potongan nominal (bukan persen)'),
              value: pakaiNominal,
              onChanged: (v) => setState(() => pakaiNominal = v),
            ),
            if (pakaiNominal)
              TextFormField(
                controller: diskonNominalC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Potongan Nominal (Rp)', hintText: '5000'),
              )
            else
              TextFormField(
                controller: diskonPersenC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Diskon Persen (%)', hintText: '10'),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: minBelanjaC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Minimal Belanja (Rp)', hintText: '0 = tanpa minimal'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(berlakuHingga == null ? 'Tidak ada batas waktu' : 'Berlaku sampai ${_fmt(berlakuHingga!)}', style: const TextStyle(fontWeight: FontWeight.w600))),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(berlakuHingga == null ? 'Atur' : 'Ubah'),
                ),
                if (berlakuHingga != null)
                  IconButton(onPressed: () => setState(() => berlakuHingga = null), icon: const Icon(Icons.clear_rounded, size: 18)),
              ],
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Aktif'), value: aktif, onChanged: (v) => setState(() => aktif = v)),
            const SizedBox(height: 16),
            SizedBox(height: 48, child: FilledButton(onPressed: _saving ? null : save, child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Simpan Voucher'))),
          ],
        ),
      ),
    );
  }
}
