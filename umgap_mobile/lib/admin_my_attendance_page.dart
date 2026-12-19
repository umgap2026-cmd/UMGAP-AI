import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';
import 'attendance_widgets.dart';
import 'cache_service.dart';
import 'u_kit.dart';

class AdminMyAttendancePage extends StatefulWidget {
  const AdminMyAttendancePage({super.key});

  @override
  State<AdminMyAttendancePage> createState() => _AdminMyAttendancePageState();
}

class _AdminMyAttendancePageState extends State<AdminMyAttendancePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  String selectedType = "ONTIME";
  final noteController = TextEditingController();

  bool loading        = false;
  bool locationLoading = false;
  String locationText = "Lokasi belum diambil";
  double? latitude;
  double? longitude;
  File? selfieFile;
  final ImagePicker picker = ImagePicker();

  bool historyLoading = true;
  List<dynamic> histories = [];

  bool checkoutLoading = false;

  final List<Map<String, dynamic>> _types = [
    {"value": "ONTIME", "label": "Hadir",       "icon": Icons.check_circle_rounded,    "color": UColors.success},
    {"value": "LATE",   "label": "Terlambat",   "icon": Icons.schedule_rounded,         "color": UColors.warning},
    {"value": "SICK",   "label": "Sakit",        "icon": Icons.medical_services_rounded, "color": UColors.pink},
    {"value": "LEAVE",  "label": "Izin",         "icon": Icons.beach_access_rounded,     "color": UColors.info},
    {"value": "ABSENT", "label": "Tidak Hadir", "icon": Icons.cancel_rounded,           "color": UColors.danger},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    getLocation();
    loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> loadHistory() async {
    final cached = await CacheService.getList(CacheService.kAttendanceMyAdmin);
    if (cached != null && mounted) setState(() { histories = cached; historyLoading = false; });
    try {
      final result = await ApiService.getMyAttendanceHistory();
      if (!mounted) return;
      await CacheService.set(CacheService.kAttendanceMyAdmin, result);
      setState(() { histories = result; historyLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => historyLoading = false);
      if (histories.isEmpty) _showSnack("Gagal memuat riwayat: $e", isError: true);
    }
  }

  Future<void> getLocation() async {
    setState(() => locationLoading = true);
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showSnack("GPS belum aktif", isError: true);
      setState(() => locationLoading = false);
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      _showSnack("Izin lokasi ditolak", isError: true);
      setState(() => locationLoading = false);
      return;
    }
    final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    if (!mounted) return;
    setState(() {
      latitude = position.latitude;
      longitude = position.longitude;
      locationText = "${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}";
      locationLoading = false;
    });
  }

  Future<void> takeSelfie() async {
    final XFile? photo = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 70,
    );
    if (photo == null) return;
    setState(() => selfieFile = File(photo.path));
  }

  Future<void> submitAttendance() async {
    if (latitude == null || longitude == null) { _showSnack("Ambil lokasi dulu", isError: true); return; }
    if (selfieFile == null) { _showSnack("Ambil selfie dulu", isError: true); return; }

    setState(() => loading = true);
    try {
      final result = await ApiService.submitAttendance(
        attendanceType: selectedType, latitude: latitude!, longitude: longitude!,
        selfieFile: selfieFile!, note: noteController.text,
      );
      if (!mounted) return;
      _showSnack(result["message"] ?? "Absensi berhasil");
      setState(() { noteController.clear(); selfieFile = null; });
      await loadHistory();
      _tabController.animateTo(1);
    } catch (e) {
      if (!mounted) return;
      _showSnack("Gagal absensi: $e", isError: true);
    }
    if (mounted) setState(() => loading = false);
  }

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
    setState(() => checkoutLoading = true);
    try {
      final res = await ApiService.checkOut();
      if (!mounted) return;
      _showSnack(res["message"]?.toString() ?? "Check-out berhasil");
      await loadHistory();
    } catch (e) {
      if (!mounted) return;
      _showSnack("Gagal: $e", isError: true);
    }
    if (mounted) setState(() => checkoutLoading = false);
  }

  Future<void> openMap(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      _showSnack("Tidak bisa membuka lokasi", isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) =>
      uSnack(context, msg, isError: isError);

  String readValue(Map item, List<String> keys) {
    for (final k in keys) {
      final v = item[k];
      if (v != null && v.toString().trim().isNotEmpty) return v.toString();
    }
    return "-";
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Absen Saya',
      subtitle: uDateLabel(DateTime.now().toIso8601String()),
      headerChild: UTabSwitch(
        controller: _tabController,
        labels: const ['Form Absen', 'Riwayat Saya'],
        icons: const [Icons.fingerprint_rounded, Icons.history_rounded],
      ),
      bottomBar: AnimatedBuilder(
        animation: _tabController,
        builder: (_, __) => _tabController.index != 0
            ? const SizedBox.shrink()
            : AttendanceSubmitBar(
                hasLocation: latitude != null,
                hasSelfie: selfieFile != null,
                loading: loading,
                onSubmit: submitAttendance,
              ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [buildFormTab(), buildHistoryTab()],
      ),
    );
  }

  Widget buildFormTab() {
    final todayRow      = _todayRow;
    final todayCheckout = todayRow != null ? readValue(todayRow, ["checkout_at"]) : "-";

    return AttendanceForm(
      types: _types,
      selectedType: selectedType,
      onType: (v) => setState(() => selectedType = v),
      noteController: noteController,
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

  Widget buildHistoryTab() {
    if (historyLoading) return const USkeletonList();
    return RefreshIndicator(
      color: UColors.primary,
      onRefresh: loadHistory,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.all(USpace.base),
        children: [
          if (histories.isEmpty)
            const UEmptyState(
              icon: Icons.history_rounded,
              title: 'Belum ada riwayat absen saya',
              subtitle: 'Absensi yang kamu kirim akan muncul di sini.',
            ),
          for (final h in histories)
            AttendanceLogCard(
              type:         readValue(h as Map, ["arrival_type"]),
              status:       readValue(h, ["status"]),
              date:         readValue(h, ["work_date"]),
              checkin:      readValue(h, ["checkin_at"]),
              checkout:     readValue(h, ["checkout_at"]),
              checkoutAuto: h["checkout_auto"] == true,
              note:         readValue(h, ["note"]),
              photoUrl:     readValue(h, ["photo_url"]),
              mapUrl:       readValue(h, ["map_url"]),
              onMap:        openMap,
            ),
        ],
      ),
    );
  }
}
