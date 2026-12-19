import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';
import 'attendance_widgets.dart';
import 'cache_service.dart';
import 'u_kit.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});
  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage>
    with TickerProviderStateMixin {
  late TabController       _tabCtrl;

  // ── Form state ────────────────────────────
  String  selectedType    = "ONTIME";
  final   noteCtrl        = TextEditingController();
  bool    loading         = false;
  bool    locationLoading = false;
  String  locationText    = "Belum diambil";
  double? latitude;
  double? longitude;
  File?   selfieFile;
  final   picker          = ImagePicker();

  // ── History & profil ──────────────────────
  bool                 historyLoading = true;
  List<dynamic>        histories      = [];
  Map<String, dynamic> _meUser        = {};

  // ── Check-out ──────────────────────────────
  bool checkoutLoading = false;

  // ── Tipe kehadiran ────────────────────────
  final List<Map<String, dynamic>> _types = [
    {"value":"ONTIME", "label":"Hadir",      "icon":Icons.check_circle_rounded,    "color":UColors.success},
    {"value":"LATE",   "label":"Terlambat",  "icon":Icons.schedule_rounded,        "color":UColors.warning},
    {"value":"SICK",   "label":"Sakit",      "icon":Icons.medical_services_rounded,"color":UColors.pink},
    {"value":"LEAVE",  "label":"Izin",       "icon":Icons.beach_access_rounded,    "color":UColors.info},
    {"value":"ABSENT", "label":"Tidak Hadir","icon":Icons.cancel_rounded,          "color":UColors.danger},
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl   = TabController(length: 2, vsync: this);
    getLocation();
    loadHistory();
    _loadMe();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    noteCtrl.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════
  //  DATA METHODS  (semua fungsi dipertahankan)
  // ══════════════════════════════════════════

  Future<void> loadHistory() async {
    final cached = await CacheService.getList(CacheService.kAttendanceHistory);
    if (cached != null && mounted) setState(() { histories = cached; historyLoading = false; });
    try {
      final r = await ApiService.getAttendanceHistory();
      if (!mounted) return;
      await CacheService.set(CacheService.kAttendanceHistory, r);
      setState(() { histories = r; historyLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => historyLoading = false);
      if (histories.isEmpty) _snack("Gagal memuat riwayat: $e", isError: true);
    }
  }

  Future<void> _loadMe() async {
    try {
      final r = await ApiService.getMe();
      if (!mounted) return;
      final u = r['user'] != null
          ? Map<String, dynamic>.from(r['user'] as Map)
          : Map<String, dynamic>.from(r);
      setState(() => _meUser = u);
    } catch (_) {}
  }

  Future<void> getLocation() async {
    setState(() => locationLoading = true);
    bool svcOn = await Geolocator.isLocationServiceEnabled();
    if (!svcOn) {
      _snack("GPS belum aktif", isError: true);
      setState(() => locationLoading = false); return;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      _snack("Izin lokasi ditolak", isError: true);
      setState(() => locationLoading = false); return;
    }
    final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
    if (!mounted) return;
    setState(() {
      latitude     = pos.latitude;
      longitude    = pos.longitude;
      locationText = "${pos.latitude.toStringAsFixed(5)}, "
          "${pos.longitude.toStringAsFixed(5)}";
      locationLoading = false;
    });
  }

  Future<void> takeSelfie() async {
    HapticFeedback.lightImpact();
    final f = await picker.pickImage(
      source:               ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality:          70,
    );
    if (f == null) return;
    setState(() => selfieFile = File(f.path));
    HapticFeedback.mediumImpact();
  }

  Future<void> submitAttendance() async {
    if (latitude == null || longitude == null) {
      HapticFeedback.vibrate();
      _snack("Ambil lokasi GPS dulu", isError: true); return;
    }
    if (selfieFile == null) {
      HapticFeedback.vibrate();
      _snack("Ambil foto selfie dulu", isError: true); return;
    }
    HapticFeedback.heavyImpact();
    setState(() => loading = true);
    try {
      final res = await ApiService.submitAttendance(
        attendanceType: selectedType,
        latitude:       latitude!,
        longitude:      longitude!,
        selfieFile:     selfieFile!,
        note:           noteCtrl.text,
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      _snack(res["message"] ?? "Absensi berhasil");
      setState(() { noteCtrl.clear(); selfieFile = null; });
      await loadHistory();
      _tabCtrl.animateTo(1);
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.vibrate();
      _snack("Gagal: $e", isError: true);
    }
    if (mounted) setState(() => loading = false);
  }

  /// Data absensi hari ini dari `histories` (kalau sudah check-in & disetujui).
  Map<String, dynamic>? get _todayRow {
    final n = DateTime.now();
    final todayStr = "${n.year.toString().padLeft(4, '0')}-"
        "${n.month.toString().padLeft(2, '0')}-"
        "${n.day.toString().padLeft(2, '0')}";
    for (final h in histories) {
      final m = h as Map;
      if (readValue(m, ["work_date"]) == todayStr) {
        return Map<String, dynamic>.from(m);
      }
    }
    return null;
  }

  Future<void> checkOut() async {
    HapticFeedback.mediumImpact();
    setState(() => checkoutLoading = true);
    try {
      final res = await ApiService.checkOut();
      if (!mounted) return;
      HapticFeedback.lightImpact();
      _snack(res["message"]?.toString() ?? "Check-out berhasil");
      await loadHistory();
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.vibrate();
      _snack("Gagal: $e", isError: true);
    }
    if (mounted) setState(() => checkoutLoading = false);
  }

  void _snack(String msg, {bool isError = false}) =>
      uSnack(context, msg, isError: isError);

  // ══════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Absensi',
      subtitle: _shortDate(),
      headerChild: UTabSwitch(
        controller: _tabCtrl,
        labels: const ['Form Absen', 'Riwayat'],
        icons: const [Icons.fingerprint_rounded, Icons.history_rounded],
      ),
      bottomBar: AnimatedBuilder(
        animation: _tabCtrl,
        builder: (_, __) => _tabCtrl.index != 0
            ? const SizedBox.shrink()
            : AttendanceSubmitBar(
                hasLocation: latitude != null,
                hasSelfie: selfieFile != null,
                loading: loading,
                onSubmit: submitAttendance,
              ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        physics: const NeverScrollableScrollPhysics(),
        children: [_buildFormTab(), _buildHistoryTab()],
      ),
    );
  }

  Widget _buildFormTab() {
    final todayRow      = _todayRow;
    final todayCheckout = todayRow != null ? readValue(todayRow, ["checkout_at"]) : "-";

    return AttendanceForm(
      types: _types,
      selectedType: selectedType,
      onType: (v) => setState(() => selectedType = v),
      noteController: noteCtrl,
      hasLocation: latitude != null,
      locationLoading: locationLoading,
      locationText: locationText,
      onLocation: getLocation,
      selfie: selfieFile,
      onSelfie: takeSelfie,
      onClearSelfie: () => setState(() => selfieFile = null),
      canCheckout: todayRow != null,
      checkoutTime: todayCheckout == "-" ? null : todayCheckout,
      checkoutLoading: checkoutLoading,
      onCheckout: checkOut,
    );
  }

  // ══════════════════════════════════════════
  //  HISTORY TAB  (semua fungsi utuh)
  // ══════════════════════════════════════════

  String readValue(Map item, List<String> keys) {
    for (final k in keys) {
      final v = item[k];
      if (v != null && v.toString().trim().isNotEmpty) return v.toString();
    }
    return "-";
  }

  Map<String, int> get _thisMonthStats {
    final now   = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2,'0')}';
    int present=0, sick=0, leave=0, absent=0, late=0;
    for (final r in histories) {
      final wd  = readValue(r as Map, ['work_date']);
      if (!wd.startsWith(month)) continue;
      final st  = readValue(r, ['status']).toUpperCase();
      final arr = readValue(r, ['arrival_type']).toUpperCase();
      if (st == 'PRESENT') {
        present++;
        if (arr == 'LATE') late++;
      } else if (st == 'SICK') {
        sick++;
      } else if (st == 'LEAVE') {
        leave++;
      } else if (st == 'ABSENT') {
        absent++;
      }
    }
    return {'present':present,'sick':sick,'leave':leave,'absent':absent,'late':late};
  }

  int get _gajiEstimasi {
    final s   = _thisMonthStats;
    final d   = (_meUser['daily_salary']   as num?)?.toInt() ?? 0;
    final m   = (_meUser['monthly_salary'] as num?)?.toInt() ?? 0;
    final typ = '${_meUser['salary_type'] ?? 'daily'}';
    if (typ == 'monthly') return m;
    return ((s['present']??0) + (s['sick']??0) + (s['leave']??0)) * d;
  }

  String _rpFormat(int v) {
    if (v == 0) return 'Rp -';
    return 'Rp ${v.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
  }

  Widget _buildHistoryTab() {
    if (historyLoading) return const USkeletonList(hero: true, heroHeight: 190);

    final stats = _thisMonthStats;
    final now   = DateTime.now();

    return RefreshIndicator(
      color:     UColors.primary,
      onRefresh: () async { await loadHistory(); await _loadMe(); },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        children: [
          UGlassHero(
            accent: UColors.roleEmployee,
            child: Column(children: [
              UHeroAmount(
                label: 'Estimasi Gaji · ${uMonthNames[now.month - 1]} ${now.year}',
                value: _rpFormat(_gajiEstimasi),
              ),
              const SizedBox(height: USpace.base),
              Row(children: [
                for (final (label, key, color) in const [
                  ('Hadir', 'present', UColors.onGlassGreen),
                  ('Telat', 'late', UColors.onGlassAmber),
                  ('Sakit', 'sick', UColors.onGlassPurple),
                  ('Izin', 'leave', UColors.onGlassBlue),
                  ('Absen', 'absent', UColors.onGlassRed),
                ]) ...[
                  if (key != 'present') const SizedBox(width: USpace.xs + 2),
                  Expanded(
                    child: UMiniStat(
                      value: '${stats[key]}', label: label, onGlass: true,
                      color: stats[key] == 0 ? Colors.white38 : color,
                    ),
                  ),
                ],
              ]),
            ]),
          ),
          const SizedBox(height: USpace.lg),
          const USectionHeader(title: 'Riwayat Absensi'),
          const SizedBox(height: USpace.md),
          if (histories.isEmpty)
            const UEmptyState(
              icon: Icons.history_rounded,
              title: 'Belum ada riwayat absensi',
              subtitle: 'Absensi yang kamu kirim akan muncul di sini.',
            )
          else
            ...histories.map((item) {
              final m = item as Map<String, dynamic>;
              return AttendanceLogCard(
                type:         readValue(m, ["arrival_type","attendance_type"]),
                status:       readValue(m, ["status","approval_status"]),
                date:         readValue(m, ["work_date"]),
                checkin:      readValue(m, ["checkin_at","created_at"]),
                checkout:     readValue(m, ["checkout_at"]),
                checkoutAuto: m["checkout_auto"] == true,
                note:         readValue(m, ["note","notes"]),
              );
            }),
        ],
      ),
    );
  }

  String _shortDate() {
    final n = DateTime.now();
    const m = ['','Jan','Feb','Mar','Apr','Mei','Jun',
      'Jul','Agu','Sep','Okt','Nov','Des'];
    return "${n.day} ${m[n.month]} ${n.year}";
  }
}
