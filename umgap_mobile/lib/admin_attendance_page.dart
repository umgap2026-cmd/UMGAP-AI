import 'package:flutter/material.dart';
import 'admin_my_attendance_page.dart';
import 'admin_attendance_history_page.dart';
import 'admin_submit_attendance_page.dart';
import 'u_kit.dart';

class AdminAttendancePage extends StatelessWidget {
  const AdminAttendancePage({super.key});

  static const _menus = [
    _AttMenu(
      title:    'Absen Saya',
      subtitle: 'Input & lihat riwayat absensi saya sendiri',
      icon:     Icons.fingerprint_rounded,
      color:    UColors.primary,
      page:     _PageKey.mySelf,
    ),
    _AttMenu(
      title:    'Absen Karyawan',
      subtitle: 'Absenkan karyawan yang tidak punya HP',
      icon:     Icons.groups_rounded,
      color:    UColors.teal,
      page:     _PageKey.submit,
    ),
    _AttMenu(
      title:    'Riwayat Absensi',
      subtitle: 'Lihat seluruh rekap absensi karyawan',
      icon:     Icons.history_rounded,
      color:    UColors.purple,
      page:     _PageKey.history,
    ),
  ];

  @override
  Widget build(BuildContext context) => UAppScaffold(
    title: 'Absensi Admin',
    subtitle: 'Kelola semua absensi tim',
    body: ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(USpace.base),
      itemCount: _menus.length,
      separatorBuilder: (_, __) => const SizedBox(height: USpace.md),
      itemBuilder: (_, i) {
        final m = _menus[i];
        return UListItem(
          padding: const EdgeInsets.all(USpace.base),
          leading: UIconTile(m.icon, color: m.color, size: 50),
          title: m.title,
          subtitle: m.subtitle,
          trailing: const Icon(Icons.chevron_right_rounded, color: UColors.textLight),
          onTap: () => _navigate(context, m.page),
        );
      },
    ),
  );

  void _navigate(BuildContext context, _PageKey page) {
    Widget dest;
    switch (page) {
      case _PageKey.mySelf:
        dest = const AdminMyAttendancePage();
        break;
      case _PageKey.submit:
        dest = const AdminSubmitAttendancePage();
        break;
      case _PageKey.history:
        dest = const AdminAttendanceHistoryPage();
        break;
    }
    Navigator.push(context, uRoute(dest));
  }
}

enum _PageKey { mySelf, submit, history }

class _AttMenu {
  final String   title, subtitle;
  final IconData icon;
  final Color    color;
  final _PageKey page;
  const _AttMenu({required this.title, required this.subtitle,
    required this.icon, required this.color,
    required this.page});
}
