import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_store.dart';
import '../app_models.dart';

class AdminUsers extends StatefulWidget {
  const AdminUsers({super.key});
  @override
  State<AdminUsers> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<AdminUsers> {
  String q = '';
  UserRole? filter;
  int page = 0;
  final pageSize = 6;

  List<AppUser> get filtered {
    return AppStore.users.where((u) {
      if (filter != null && u.role != filter) return false;
      if (q.isEmpty) return true;
      final s = q.toLowerCase();
      return u.nama.toLowerCase().contains(s) || u.email.toLowerCase().contains(s) || u.identitas.toLowerCase().contains(s);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = filtered;
    final totalPages = (list.length / pageSize).ceil().clamp(1, 999);
    if (page >= totalPages) page = totalPages - 1;
    if (page < 0) page = 0;
    final paged = list.skip(page * pageSize).take(pageSize).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('Management Pengguna', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                const Spacer(),
                FilledButton.icon(onPressed: () => _openForm(context), icon: const Icon(Icons.person_add_rounded, size: 18), label: const Text('Tambah')),
              ],
            ),
            const SizedBox(height: 4),
            Text('Kelola akun Admin, Kasir, dan Customer. Pencarian, filter role, pagination, hapus dengan konfirmasi.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(hintText: 'Cari nama / email / identitas', prefixIcon: Icon(Icons.search_rounded)),
                            onChanged: (v) => setState(() {
                              q = v;
                              page = 0;
                            }),
                          ),
                        ),
                        const SizedBox(width: 12),
                        DropdownButton<UserRole?>(
                          value: filter,
                          hint: const Text('Semua role'),
                          items: [
                            const DropdownMenuItem(value: null, child: Text('Semua role')),
                            ...UserRole.values.map((r) => DropdownMenuItem(value: r, child: Text(roleLabel(r)))),
                          ],
                          onChanged: (v) => setState(() {
                            filter = v;
                            page = 0;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (list.isEmpty)
                      emptyState(icon: Icons.people_outline_rounded, title: 'Tidak ada pengguna', subtitle: 'Coba ubah pencarian atau filter.')
                    else ...[
                      // table responsive
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(AppTheme.bg),
                          columns: const [
                            DataColumn(label: Text('Nama', style: TextStyle(fontWeight: FontWeight.w800))),
                            DataColumn(label: Text('Email')),
                            DataColumn(label: Text('Role')),
                            DataColumn(label: Text('Identitas')),
                            DataColumn(label: Text('Aksi')),
                          ],
                          rows: paged.map((u) {
                            return DataRow(cells: [
                              DataCell(Row(children: [
                                CircleAvatar(radius: 16, backgroundColor: AppTheme.cream, child: Text(u.nama.isNotEmpty ? u.nama[0].toUpperCase() : '?', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.emerald, fontSize: 12))),
                                const SizedBox(width: 8),
                                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(u.nama, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  if (u.kelas != null) Text(u.kelas!, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                                ]),
                              ])),
                              DataCell(Text(u.email, style: const TextStyle(fontSize: 12))),
                              DataCell(badgeRole(roleLabel(u.role))),
                              DataCell(Text(u.identitas, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                              DataCell(Row(children: [
                                IconButton(tooltip: 'Edit', onPressed: () => _openForm(context, existing: u), icon: const Icon(Icons.edit_rounded, size: 18, color: AppTheme.emerald)),
                                IconButton(
                                  tooltip: 'Hapus',
                                  onPressed: () async {
                                    final ok = await confirmDelete(context, title: 'Hapus ${u.nama}?', body: 'Data pengguna akan dihapus permanen. Lanjutkan?');
                                    if (ok && context.mounted) {
                                      try {
                                        await AppStore.deleteUser(u.id);
                                        if (!context.mounted) return;
                                        setState(() {});
                                        showSuccess(context, 'Pengguna dihapus.');
                                      } catch (e) {
                                        if (!context.mounted) return;
                                        final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
                                        showError(context, raw.isEmpty ? 'Gagal menghapus pengguna.' : raw);
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFDC2626)),
                                ),
                              ])),
                            ]);
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text('Halaman ${page + 1} / $totalPages • ${list.length} data', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                          const Spacer(),
                          IconButton(onPressed: page > 0 ? () => setState(() => page--) : null, icon: const Icon(Icons.chevron_left_rounded)),
                          IconButton(onPressed: page < totalPages - 1 ? () => setState(() => page++) : null, icon: const Icon(Icons.chevron_right_rounded)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openForm(BuildContext context, {AppUser? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _UserForm(existing: existing, onSaved: () => setState(() {})),
      ),
    );
  }
}

class _UserForm extends StatefulWidget {
  final AppUser? existing;
  final VoidCallback onSaved;
  const _UserForm({this.existing, required this.onSaved});
  @override
  State<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<_UserForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController namaC, emailC, passC, idC, kelasC;
  late UserRole role;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    namaC = TextEditingController(text: e?.nama ?? '');
    emailC = TextEditingController(text: e?.email ?? '');
    passC = TextEditingController(text: e?.password ?? '');
    idC = TextEditingController(text: e?.identitas ?? '');
    kelasC = TextEditingController(text: e?.kelas ?? '');
    role = e?.role ?? UserRole.customer;
  }

  @override
  void dispose() {
    namaC.dispose();
    emailC.dispose();
    passC.dispose();
    idC.dispose();
    kelasC.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final isEdit = widget.existing != null;
    // validasi email unik
    final email = emailC.text.trim();
    final exists = AppStore.users.any((u) => u.email.toLowerCase() == email.toLowerCase() && u.id != widget.existing?.id);
    if (exists) {
      showError(context, 'Email sudah terdaftar.');
      return;
    }
    final user = AppUser(
      id: widget.existing?.id ?? 'u${DateTime.now().millisecondsSinceEpoch}',
      nama: namaC.text.trim(),
      email: email,
      password: passC.text,
      role: role,
      identitas: idC.text.trim(),
      kelas: role == UserRole.customer ? kelasC.text.trim() : null,
    );
    setState(() => _saving = true);
    try {
      if (isEdit) {
        await AppStore.updateUser(user);
        if (!mounted) return;
        showSuccess(context, 'Pengguna diperbarui.');
      } else {
        await AppStore.addUser(user);
        if (!mounted) return;
        showSuccess(context, 'Pengguna ditambahkan.');
      }
      widget.onSaved();
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
      showError(context, raw.isEmpty ? 'Gagal menyimpan pengguna.' : raw);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.line, borderRadius: BorderRadius.circular(999)))),
            const SizedBox(height: 16),
            Text(widget.existing == null ? 'Tambah Pengguna' : 'Edit Pengguna', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 4),
            Text('Validasi sisi klien + cek duplikat email. Identitas dinamis per role.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
            const SizedBox(height: 16),
            DropdownButtonFormField<UserRole>(
              initialValue: role,
              decoration: const InputDecoration(labelText: 'Role', prefixIcon: Icon(Icons.badge_rounded)),
              items: UserRole.values.map((r) => DropdownMenuItem(value: r, child: Text(roleLabel(r)))).toList(),
              onChanged: (v) => setState(() => role = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: namaC, decoration: const InputDecoration(labelText: 'Nama', prefixIcon: Icon(Icons.person_outline_rounded)), validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : (v.trim().length < 3 ? 'Minimal 3 karakter' : null)),
            const SizedBox(height: 12),
            TextFormField(controller: emailC, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)), validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Wajib diisi';
              if (!v.contains('@')) return 'Email tidak valid';
              return null;
            }),
            const SizedBox(height: 12),
            TextFormField(controller: passC, obscureText: true, decoration: const InputDecoration(labelText: 'Password (hash di server)', prefixIcon: Icon(Icons.lock_outline_rounded)), validator: (v) => v == null || v.length < 4 ? 'Minimal 4 karakter' : null),
            const SizedBox(height: 12),
            TextFormField(
              controller: idC,
              decoration: InputDecoration(labelText: role == UserRole.admin ? 'ID Admin' : role == UserRole.kasir ? 'ID Kasir' : 'NIM', prefixIcon: const Icon(Icons.fingerprint_rounded)),
              validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            if (role == UserRole.customer) ...[
              const SizedBox(height: 12),
              TextFormField(controller: kelasC, decoration: const InputDecoration(labelText: 'Kelas', hintText: 'contoh: TI-3A', prefixIcon: Icon(Icons.class_rounded)), validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi untuk Customer' : null),
            ],
            const SizedBox(height: 18),
            SizedBox(height: 48, child: FilledButton(onPressed: _saving ? null : save, child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(widget.existing == null ? 'Simpan' : 'Perbarui'))),
          ],
        ),
      ),
    );
  }
}
