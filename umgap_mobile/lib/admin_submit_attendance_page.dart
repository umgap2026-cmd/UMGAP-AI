import 'package:flutter/material.dart';
import 'api_service.dart';
import 'admin_attendance_history_page.dart';
import 'attendance_widgets.dart';
import 'u_kit.dart';

class AdminSubmitAttendancePage extends StatefulWidget {
  const AdminSubmitAttendancePage({super.key});

  @override
  State<AdminSubmitAttendancePage> createState() => _AdminSubmitAttendancePageState();
}

class _AdminSubmitAttendancePageState extends State<AdminSubmitAttendancePage> {
  bool loadingEmployees = true;
  bool submitting       = false;

  List<dynamic> employees      = [];
  Map<String, dynamic>? selectedEmployee;
  String selectedType          = "ONTIME";
  final noteController         = TextEditingController();
  TimeOfDay? manualTime;
  TimeOfDay? manualCheckoutTime;
  bool checkoutEmployeeLoading = false;

  final List<Map<String, dynamic>> _types = [
    {"value": "ONTIME",  "label": "Tepat Waktu",  "icon": Icons.check_circle_rounded,    "color": UColors.success},
    {"value": "LATE",    "label": "Terlambat",    "icon": Icons.schedule_rounded,         "color": UColors.warning},
    {"value": "SICK",    "label": "Sakit",        "icon": Icons.medical_services_rounded, "color": UColors.pink},
    {"value": "LEAVE",   "label": "Izin",         "icon": Icons.beach_access_rounded,     "color": UColors.info},
    {"value": "ABSENT",  "label": "Tidak Masuk",  "icon": Icons.cancel_rounded,           "color": UColors.danger},
  ];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    try {
      final result = await ApiService.getUsers();
      if (!mounted) return;
      final emp = result.where((e) {
        final m = Map<String, dynamic>.from(e);
        return (m['role'] ?? '') == 'employee';
      }).toList();
      setState(() {
        employees        = emp;
        selectedEmployee = emp.isNotEmpty ? Map<String, dynamic>.from(emp.first) : null;
        loadingEmployees = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loadingEmployees = false);
      _showSnack("Gagal memuat karyawan: $e", isError: true);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: manualTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => manualTime = picked);
  }

  Future<void> _pickCheckoutTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: manualCheckoutTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => manualCheckoutTime = picked);
  }

  Future<void> _submit() async {
    if (selectedEmployee == null) {
      _showSnack("Pilih karyawan terlebih dahulu", isError: true);
      return;
    }

    setState(() => submitting = true);

    try {
      String? manualCheckin;
      if (manualTime != null) {
        final h = manualTime!.hour.toString().padLeft(2, '0');
        final m = manualTime!.minute.toString().padLeft(2, '0');
        manualCheckin = "$h:$m";
      }

      String? manualCheckout;
      if (manualCheckoutTime != null) {
        final h = manualCheckoutTime!.hour.toString().padLeft(2, '0');
        final m = manualCheckoutTime!.minute.toString().padLeft(2, '0');
        manualCheckout = "$h:$m";
      }

      await ApiService.adminSubmitAttendanceForEmployee(
        userId:         selectedEmployee!['id'] as int,
        arrivalType:    selectedType,
        note:           noteController.text.trim(),
        manualCheckin:  manualCheckin,
        manualCheckout: manualCheckout,
      );

      if (!mounted) return;

      // Tampilkan konfirmasi sukses dengan dialog, lalu langsung buka history
      // supaya admin bisa verifikasi data tersimpan
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => UDialog(
          icon: Icons.check_circle_rounded,
          iconColor: UColors.success,
          title: "Absensi ${selectedEmployee!['name']} berhasil dicatat",
          message: "Buka riwayat untuk memverifikasi data?",
          actions: [
            USecondaryButton(
              label: 'Tutup',
              height: 46,
              color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx),
            ),
            UPrimaryButton(
              label: 'Lihat Riwayat',
              height: 46,
              onPressed: () {
                Navigator.pop(ctx);
                // Buka history page sehingga admin bisa langsung verifikasi
                Navigator.push(context, uRoute(const AdminAttendanceHistoryPage()));
              },
            ),
          ],
        ),
      );

      // Reset form setelah dialog ditutup
      if (mounted) {
        setState(() {
          noteController.clear();
          manualTime         = null;
          manualCheckoutTime = null;
          selectedType       = "ONTIME";
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack("Gagal: $e", isError: true);
    }

    if (mounted) setState(() => submitting = false);
  }

  Future<void> _checkoutSelectedEmployee() async {
    if (selectedEmployee == null) {
      _showSnack("Pilih karyawan terlebih dahulu", isError: true);
      return;
    }
    setState(() => checkoutEmployeeLoading = true);
    try {
      final res = await ApiService.checkOutEmployee(selectedEmployee!['id'] as int);
      if (!mounted) return;
      _showSnack(res["message"]?.toString() ?? "Karyawan berhasil di-checkout.");
    } catch (e) {
      if (!mounted) return;
      _showSnack("Gagal: $e", isError: true);
    }
    if (mounted) setState(() => checkoutEmployeeLoading = false);
  }

  void _showSnack(String msg, {bool isError = false}) =>
      uSnack(context, msg, isError: isError);

  String? _hm(TimeOfDay? t) => t == null
      ? null
      : "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";

  Future<void> _pickEmployee() async {
    final picked = await uShowSheet<Map<String, dynamic>>(
      context,
      (ctx) => USheet(
        title: 'Pilih Karyawan',
        subtitle: '${employees.length} karyawan',
        icon: Icons.groups_rounded,
        heightFactor: 0.7,
        child: UCard(
          padding: const EdgeInsets.symmetric(horizontal: USpace.md + 2, vertical: USpace.xs),
          child: Column(children: [
            for (final e in employees.map((e) => Map<String, dynamic>.from(e)))
              UListItem(
                card: false,
                leading: UAvatar(name: '${e['name']}', size: 40),
                title: '${e['name']}',
                subtitle: '${e['email']}',
                subtitleMaxLines: 1,
                trailing: e['id'] == selectedEmployee?['id']
                    ? const Icon(Icons.check_circle_rounded, color: UColors.primary, size: 22)
                    : null,
                onTap: () => Navigator.pop(ctx, e),
              ),
          ]),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => selectedEmployee = picked);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: USpace.md);
    final emp = selectedEmployee;

    return UAppScaffold(
      title: 'Absen Karyawan',
      subtitle: 'Untuk karyawan yang tidak punya HP',
      bottomBar: loadingEmployees
          ? null
          : UBottomBar(
              child: UPrimaryButton(
                label: 'Submit Absensi',
                icon: Icons.check_circle_rounded,
                height: 54,
                loading: submitting,
                onPressed: employees.isEmpty ? null : _submit,
              ),
            ),
      body: loadingEmployees
          ? const USkeletonList(count: 4)
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(USpace.base),
              children: [
                USectionCard(
                  title: 'Karyawan',
                  icon: Icons.groups_rounded,
                  child: employees.isEmpty || emp == null
                      ? const UInfoBox('Tidak ada karyawan ditemukan',
                          variant: UInfoBoxVariant.error)
                      : Column(children: [
                          UListItem(
                            card: false,
                            padding: EdgeInsets.zero,
                            leading: UAvatar(name: '${emp['name']}'),
                            title: '${emp['name']}',
                            subtitle: '${emp['email']}',
                            subtitleMaxLines: 1,
                            trailing: UTonalButton(label: 'Ganti', onTap: _pickEmployee),
                            onTap: _pickEmployee,
                          ),
                          const Divider(height: USpace.xl, color: UColors.divider),
                          // Checkout cepat untuk yang sudah check-in sendiri
                          Row(children: [
                            const Expanded(
                              child: Text(
                                'Sudah check-in sendiri? Checkout sekarang tanpa mengubah jam masuknya.',
                                style: UText.caption,
                              ),
                            ),
                            const SizedBox(width: USpace.md),
                            UTonalButton(
                              label: 'Checkout',
                              icon: Icons.logout_rounded,
                              color: UColors.success,
                              loading: checkoutEmployeeLoading,
                              onTap: checkoutEmployeeLoading ? null : _checkoutSelectedEmployee,
                            ),
                          ]),
                        ]),
                ),
                gap,
                USectionCard(
                  title: 'Tipe Kehadiran',
                  icon: Icons.fact_check_rounded,
                  child: AttendanceTypePicker(
                    types: _types,
                    selected: selectedType,
                    onChanged: (v) => setState(() => selectedType = v),
                  ),
                ),
                gap,
                USectionCard(
                  title: 'Jam (Opsional)',
                  icon: Icons.schedule_rounded,
                  child: Column(children: [
                    UPickerField(
                      label: 'Jam Masuk',
                      icon: Icons.login_rounded,
                      value: _hm(manualTime),
                      hint: 'Kosongkan untuk jam otomatis (WIB)',
                      onTap: _pickTime,
                      onClear: () => setState(() => manualTime = null),
                    ),
                    const SizedBox(height: USpace.md),
                    UPickerField(
                      label: 'Jam Keluar',
                      icon: Icons.logout_rounded,
                      iconColor: UColors.success,
                      value: _hm(manualCheckoutTime),
                      hint: 'Kosongkan kalau belum pulang',
                      onTap: _pickCheckoutTime,
                      onClear: () => setState(() => manualCheckoutTime = null),
                    ),
                  ]),
                ),
                gap,
                USectionCard(
                  title: 'Catatan (Opsional)',
                  icon: Icons.sticky_note_2_rounded,
                  child: UField(
                    controller: noteController,
                    label: '',
                    maxLines: 3,
                    hint: 'Contoh: absen oleh admin, alasan…',
                  ),
                ),
              ],
            ),
    );
  }
}
