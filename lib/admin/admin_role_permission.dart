import 'package:flutter/material.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../app_models.dart';

class AdminRolePermission extends StatelessWidget {
  const AdminRolePermission({super.key});

  static const double _nameW = 220;
  static const double _cellW = 96;
  static const double _tableW = _nameW + _cellW * 3;

  static const List<UserRole> _roles = [UserRole.admin, UserRole.kasir, UserRole.customer];

  static const List<(String, List<UserRole>)> _permissions = [
    ('Kelola Menu', [UserRole.admin]),
    ('Kelola Pengguna', [UserRole.admin]),
    ('Kelola Pesanan', [UserRole.admin, UserRole.kasir]),
    ('Chat dengan Pembeli', [UserRole.admin, UserRole.kasir, UserRole.customer]),
    ('Lihat Laporan', [UserRole.admin, UserRole.kasir]),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Role & Permission', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          'Matriks hak akses tiap peran terhadap fitur aplikasi (hanya baca).',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        Card(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: _tableW,
              child: Column(
                children: [
                  _headerRow(),
                  const Divider(height: 1),
                  for (int i = 0; i < _permissions.length; i++) ...[
                    _permissionRow(_permissions[i]),
                    if (i != _permissions.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const _Legend(),
      ],
    );
  }

  Widget _headerRow() {
    return Container(
      color: AppTheme.primarySoft,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: _nameW,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Hak Akses', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.ink)),
            ),
          ),
          for (final r in _roles)
            SizedBox(width: _cellW, child: Center(child: badgeRole(roleLabel(r)))),
        ],
      ),
    );
  }

  Widget _permissionRow((String, List<UserRole>) perm) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: _nameW,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(perm.$1, style: TextStyle(fontSize: 13, color: AppTheme.ink)),
            ),
          ),
          for (final r in _roles)
            SizedBox(
              width: _cellW,
              child: Center(
                child: perm.$2.contains(r)
                    ? const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 20)
                    : Icon(Icons.cancel_outlined, color: AppTheme.muted, size: 20),
              ),
            ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 16),
        const SizedBox(width: 6),
        Text('Diizinkan', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(width: 16),
        Icon(Icons.cancel_outlined, color: AppTheme.muted, size: 16),
        const SizedBox(width: 6),
        Text('Tidak diizinkan', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
      ],
    );
  }
}
