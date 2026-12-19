import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'cache_service.dart';
import 'api_service.dart';
import 'u_kit.dart';

class AdminBuyPricesPage extends StatefulWidget {
  const AdminBuyPricesPage({super.key});

  @override
  State<AdminBuyPricesPage> createState() => _AdminBuyPricesPageState();
}

class _AdminBuyPricesPageState extends State<AdminBuyPricesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _addCustomMaterialController =
  TextEditingController();
  final TextEditingController _addGradeController = TextEditingController();
  final TextEditingController _addPriceController =
  TextEditingController(text: '0');
  final TextEditingController _addUnitController =
  TextEditingController(text: 'kg');
  final TextEditingController _addNoteController = TextEditingController();

  bool _loading = true;
  bool _addIsActive = true;
  bool _saving = false;
  String _selectedMaterial = 'all';
  String _search = '';
  String _statusText = 'Klik item untuk edit harga';
  String _statusType = 'idle';
  String _addMaterial = 'Tembaga';

  List<Map<String, dynamic>> _rows = [];

  static const List<String> _baseMaterials = [
    'Tembaga',
    'Kuningan',
    'Aluminium',
    'Stainless',
    'Timah & Aki',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
    _searchController.addListener(() {
      if (!mounted) return;
      setState(() => _search = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _addCustomMaterialController.dispose();
    _addGradeController.dispose();
    _addPriceController.dispose();
    _addUnitController.dispose();
    _addNoteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cached = await CacheService.get(CacheService.kBuyPrices);
    if (cached != null && mounted) {
      final rows = (cached['rows'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      setState(() {
        _rows = rows;
        _loading = false;
        _setStatus('ok', 'Data harga beli dimuat.');
      });
    }
    try {
      final data = await ApiService.getBuyPriceGroups();
      final rows = (data['rows'] as List? ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      await CacheService.set(CacheService.kBuyPrices, data);
      setState(() {
        _rows = rows;
        _loading = false;
        _setStatus('ok', 'Data harga beli dimuat.');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (_rows.isEmpty) _showSnack('Gagal memuat harga beli: $e', isError: true);
      if (_rows.isEmpty) _setStatus('err', 'Gagal memuat data');
    }
  }

  void _setStatus(String type, String text) {
    if (!mounted) return;
    setState(() {
      _statusType = type;
      _statusText = text;
    });
  }

  void _showSnack(String msg, {bool isError = false}) =>
      uSnack(context, msg, isError: isError);

  List<String> get _materialTabs {
    final set = <String>{'all', ..._baseMaterials};
    for (final row in _rows) {
      final mat = (row['material'] ?? '').toString().trim();
      if (mat.isNotEmpty) set.add(mat);
    }
    return set.toList();
  }

  Map<String, List<Map<String, dynamic>>> get _groupedRows {
    final map = <String, List<Map<String, dynamic>>>{};
    for (final row in _rows) {
      final material = (row['material'] ?? '').toString();
      final grade = (row['grade'] ?? '').toString().toLowerCase();
      final materialLower = material.toLowerCase();
      final matchMaterial =
          _selectedMaterial == 'all' || material == _selectedMaterial;
      final matchSearch = _search.isEmpty ||
          grade.contains(_search) ||
          materialLower.contains(_search);
      if (!matchMaterial || !matchSearch) continue;
      map.putIfAbsent(material, () => []).add(row);
    }
    return map;
  }

  int get _activeCount => _rows.where((e) => e['is_active'] == true).length;

  Future<void> _saveAdd() async {
    final material = _addMaterial == 'Lainnya'
        ? _addCustomMaterialController.text.trim()
        : _addMaterial;
    final grade = _addGradeController.text.trim();
    final unit = _addUnitController.text.trim().isEmpty
        ? 'kg'
        : _addUnitController.text.trim();
    final note = _addNoteController.text.trim();
    final price = double.tryParse(_addPriceController.text.trim()) ?? 0;

    if (material.isEmpty) {
      _showSnack('Kategori material wajib diisi', isError: true);
      return;
    }
    if (grade.isEmpty) {
      _showSnack('Nama barang / grade wajib diisi', isError: true);
      return;
    }

    setState(() => _saving = true);
    _setStatus('ld', 'Menambahkan harga beli...');
    try {
      final data = await ApiService.addBuyPrice(
        material: material,
        grade: grade,
        unit: unit,
        price: price,
        note: note,
        isActive: _addIsActive,
      );
      final row = Map<String, dynamic>.from(data['row'] as Map);
      if (!mounted) return;
      setState(() {
        _rows.add(row);
        _selectedMaterial = row['material'].toString();
        _addCustomMaterialController.clear();
        _addGradeController.clear();
        _addPriceController.text = '0';
        _addUnitController.text = 'kg';
        _addNoteController.clear();
        _addIsActive = true;
      });
      _setStatus('ok', 'Harga beli baru berhasil ditambahkan.');
      _showSnack('Data berhasil ditambahkan');
    } catch (e) {
      _setStatus('err', 'Gagal menambah data');
      _showSnack('Gagal menambah harga beli: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openEdit(Map<String, dynamic> row) async {
    final gradeController =
    TextEditingController(text: (row['grade'] ?? '').toString());
    final priceController =
    TextEditingController(text: '${row['price'] ?? 0}');
    final noteController =
    TextEditingController(text: (row['note'] ?? '').toString());
    bool isActive = row['is_active'] == true;

    if (!mounted) return;
    await uShowSheet<void>(
      context,
      (context) => StatefulBuilder(
        builder: (context, setModalState) => USheet(
          title: 'Edit Barang',
          subtitle: '${row['material']} • per ${row['unit'] ?? 'kg'}',
          icon: Icons.sell_rounded,
          iconColor: _materialColor('${row['material']}'),
          footer: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(
                child: USecondaryButton(
                  label: 'Hapus',
                  icon: Icons.delete_rounded,
                  color: UColors.danger,
                  height: 46,
                  onPressed: () async {
                    Navigator.pop(context);
                    await _deleteRow(row);
                  },
                ),
              ),
              const SizedBox(width: USpace.sm + 2),
              Expanded(
                child: USecondaryButton(
                  label: 'Bagikan',
                  icon: Icons.share_rounded,
                  height: 46,
                  onPressed: () async {
                    final draftRow = {
                      ...row,
                      'price': double.tryParse(
                          priceController.text.trim()) ??
                          0,
                      'note': noteController.text.trim(),
                      'is_active': isActive,
                    };
                    await _shareWhatsAppSingle(draftRow);
                  },
                ),
              ),
            ]),
            const SizedBox(height: USpace.sm + 2),
            UPrimaryButton(
              label: 'Simpan Perubahan',
              icon: Icons.check_rounded,
              onPressed: () async {
                Navigator.pop(context);
                await _updateRow(
                  row,
                  grade: gradeController.text.trim(),
                  price: double.tryParse(
                      priceController.text.trim()) ??
                      0,
                  note: noteController.text.trim(),
                  isActive: isActive,
                );
              },
            ),
          ]),
          child: Column(children: [
            UField(
              controller: gradeController,
              label: 'Nama Barang / Grade',
              prefixIcon: Icons.inventory_2_rounded,
            ),
            const SizedBox(height: USpace.md),
            UField(
              controller: priceController,
              label: 'Harga Beli',
              prefixIcon: Icons.payments_rounded,
              prefixText: 'Rp ',
              keyboard: TextInputType.number,
            ),
            const SizedBox(height: USpace.md),
            UField(
              controller: noteController,
              label: 'Catatan',
              hint: 'Opsional',
              prefixIcon: Icons.sticky_note_2_rounded,
            ),
            const SizedBox(height: USpace.md),
            USwitchRow(
              label: 'Aktif',
              caption: 'Tampil di daftar harga',
              icon: Icons.visibility_rounded,
              value: isActive,
              onChanged: (v) => setModalState(() => isActive = v),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _updateRow(
      Map<String, dynamic> row, {
        required String grade,
        required double price,
        required String note,
        required bool isActive,
      }) async {
    _setStatus('ld', 'Menyimpan perubahan...');
    try {
      final cleanGrade = grade.trim();
      if (cleanGrade.isEmpty) {
        _showSnack('Nama barang / grade wajib diisi', isError: true);
        _setStatus('err', 'Nama barang wajib diisi');
        return;
      }

      final data = await ApiService.updateBuyPrice(
        id: int.parse('${row['id']}'),
        material: row['material']?.toString(),
        grade: cleanGrade,
        unit: row['unit']?.toString(),
        price: price,
        note: note,
        isActive: isActive,
      );
      final updated = Map<String, dynamic>.from(data['row'] as Map);
      final index = _rows.indexWhere((e) => e['id'] == row['id']);
      if (index >= 0) {
        setState(() => _rows[index] = updated);
      }
      _setStatus('ok', 'Harga berhasil diperbarui.');
      _showSnack('Perubahan berhasil disimpan');
      await _sharePrompt(updated);
    } catch (e) {
      _setStatus('err', 'Gagal menyimpan perubahan');
      _showSnack('Gagal memperbarui harga beli: $e', isError: true);
    }
  }

  Future<void> _deleteRow(Map<String, dynamic> row) async {
    _setStatus('ld', 'Menghapus data...');
    try {
      await ApiService.deleteBuyPrice(int.parse('${row['id']}'));
      if (!mounted) return;
      setState(() => _rows.removeWhere((e) => e['id'] == row['id']));
      _setStatus('ok', 'Data berhasil dihapus.');
      _showSnack('Data berhasil dihapus');
    } catch (e) {
      _setStatus('err', 'Gagal menghapus data');
      _showSnack('Gagal menghapus harga beli: $e', isError: true);
    }
  }

  Future<void> _sharePrompt(Map<String, dynamic> row) async {
    final share = await uConfirm(
      context,
      icon: Icons.share_rounded,
      color: UColors.success,
      title: 'Bagikan ke WhatsApp',
      message: 'Harga sudah tersimpan. Bagikan update harga ini ke WhatsApp sekarang?',
      confirmLabel: 'Bagikan',
      cancelLabel: 'Nanti',
    );
    if (share) {
      await _shareWhatsAppSingle(row);
    }
  }

  // Share sbg GAMBAR (bukan link/teks wa.me yg tidak bisa bawa gambar) --
  // buka sheet preview yg nampilin papan harga, lalu Share.shareXFiles
  // munculin share-sheet Android/iOS dgn WhatsApp sbg salah satu pilihan
  // (user tinggal pilih WA, gambar+caption otomatis nempel di chat).
  Future<void> _shareWhatsAppSingle(Map<String, dynamic> row) async {
    await _openShareSheet([row], caption: _buildWhatsAppTextSingle(row));
  }

  Future<void> _shareWhatsAppAll() async {
    final activeRows =
    _rows.where((e) => (e['is_active'] ?? true) == true).toList();

    if (activeRows.isEmpty) {
      _showSnack('Tidak ada barang aktif untuk dibagikan', isError: true);
      return;
    }

    await _openShareSheet(activeRows, caption: _buildWhatsAppTextAll(activeRows));
  }

  Future<void> _openShareSheet(List<Map<String, dynamic>> rows,
      {required String caption}) async {
    await uShowSheet(
      context,
      (_) => _PriceShareSheet(
        rows: rows,
        caption: caption,
        dateLabel: _waHeaderDate(),
        formatPrice: _formatPrice,
        materialColor: _materialColor,
      ),
    );
  }

  String _waHeaderDate() {
    final now = DateTime.now();
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    final dayName = days[now.weekday - 1];
    final monthName = months[now.month - 1];
    return '$dayName, ${now.day} $monthName ${now.year}';
  }

  String _buildWhatsAppTextSingle(Map<String, dynamic> row) {
    final price = _formatPrice((row['price'] as num?)?.toDouble() ?? 0);
    final unit = ((row['unit'] ?? 'kg').toString()).trim().isEmpty
        ? 'kg'
        : (row['unit'] ?? 'kg').toString();
    final note = (row['note'] ?? '').toString().trim();

    return '''*Update Harga Beli ${_waHeaderDate()} ARV LOGAM*

*${row['material']}*
• ${row['grade']} — $price/$unit${note.isEmpty ? '' : ' ($note)'}

Tidak menerima barang yang bertentangan dengan HUKUM!''';
  }

  String _buildWhatsAppTextAll(List<Map<String, dynamic>> rows) {
    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final row in rows) {
      final material = (row['material'] ?? 'Lainnya').toString();
      grouped.putIfAbsent(material, () => []);
      grouped[material]!.add(row);
    }

    final buffer = StringBuffer();
    buffer.writeln('*Update Harga Beli ${_waHeaderDate()} ARV LOGAM*');
    buffer.writeln('');

    for (final material in grouped.keys) {
      buffer.writeln('*$material*');
      for (final item in grouped[material]!) {
        final grade = (item['grade'] ?? '-').toString();
        final unit = ((item['unit'] ?? 'kg').toString()).trim().isEmpty
            ? 'kg'
            : (item['unit'] ?? 'kg').toString();
        final note = (item['note'] ?? '').toString().trim();
        final price = (item['price'] as num?)?.toDouble() ?? 0;

        buffer.write('• $grade — ${_formatPrice(price)}/$unit');
        if (note.isNotEmpty) {
          buffer.write(' ($note)');
        }
        buffer.writeln();
      }
      buffer.writeln();
    }

    buffer.writeln('*(TIDAK MENERIMA BARANG YANG BERTENTANGAN DENGAN HUKUM!)*');

    return buffer.toString().trim();
  }

  String _formatPrice(double value) {
    if (value <= 0) return 'Hubungi kami';
    final fixed = value % 1 == 0
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => '.',
    );
    return parts.length > 1 && parts[1] != '0'
        ? 'Rp $whole,${parts[1]}'
        : 'Rp $whole';
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Harga Beli Scrap',
      actions: [
        UHeaderIconBtn(icon: Icons.share_rounded,
            tooltip: 'Bagikan semua sebagai gambar', onTap: _shareWhatsAppAll),
        UHeaderIconBtn(icon: Icons.refresh_rounded,
            tooltip: 'Muat ulang', onTap: _load),
      ],
      headerChild: UTabSwitch(
        controller: _tabController,
        labels: const ['Daftar Harga', 'Tambah Baru'],
        icons: const [Icons.list_alt_rounded, Icons.add_circle_rounded],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildListTab(), _buildAddTab()],
      ),
    );
  }

  Widget _buildListTab() {
    if (_loading) {
      return const USkeletonList(hero: true, heroHeight: 150, count: 4);
    }

    final groups = _groupedRows;

    return RefreshIndicator(
      color: UColors.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        children: [
          UGlassHero(
            accent: UColors.roleAdmin,
            child: Column(children: [
              const Row(children: [
                UIconTile(Icons.price_change_rounded,
                    color: Colors.white, size: 48, onGlass: true),
                SizedBox(width: USpace.md + 2),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Harga LIVE', style: UText.pageTitle),
                    SizedBox(height: 2),
                    Text('Harga aktif otomatis tampil di Website', style: UText.heroLabel),
                  ]),
                ),
              ]),
              const SizedBox(height: USpace.base),
              UStatRow(children: [
                UMiniStat(value: '${_rows.length}', label: 'Total Barang', onGlass: true),
                UMiniStat(value: '$_activeCount', label: 'Aktif', onGlass: true,
                    color: UColors.onGlassGreen),
                UMiniStat(value: '${_rows.length - _activeCount}', label: 'Disembunyikan',
                    onGlass: true, color: UColors.onGlassAmber),
              ]),
            ]),
          ),
          const SizedBox(height: USpace.md),
          _StatusBar(type: _statusType, text: _statusText),
          const SizedBox(height: USpace.md),
          USearchField(
            controller: _searchController,
            hint: 'Cari nama barang atau material…',
          ),
          const SizedBox(height: USpace.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(children: [
              for (final (i, item) in _materialTabs.indexed) ...[
                if (i > 0) const SizedBox(width: USpace.sm),
                UChoiceChip(
                  label: item == 'all' ? 'Semua' : item,
                  selected: item == _selectedMaterial,
                  color: _materialColor(item),
                  onTap: () => setState(() => _selectedMaterial = item),
                ),
              ],
            ]),
          ),
          const SizedBox(height: USpace.base),
          if (groups.isEmpty)
            const UEmptyState(
              icon: Icons.inventory_2_rounded,
              title: 'Tidak ada barang ditemukan',
            ),
          for (final entry in groups.entries)
            _MaterialGroup(
              material: entry.key,
              rows: entry.value,
              color: _materialColor(entry.key),
              formatPrice: _formatPrice,
              onTap: _openEdit,
            ),
        ],
      ),
    );
  }

  Widget _buildAddTab() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          USpace.base, USpace.base, USpace.base, USpace.x2l),
      children: [
        _StatusBar(type: _statusType, text: _statusText),
        const SizedBox(height: USpace.md),
        USectionCard(
          title: 'Tambah Barang Baru',
          icon: Icons.add_circle_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UDropdownField<String>(
                label: 'Kategori Material',
                icon: Icons.category_rounded,
                value: _addMaterial,
                items: [
                  for (final m in _baseMaterials) (m, m),
                  ('Lainnya', 'Lainnya...'),
                ],
                onChanged: (value) =>
                    setState(() => _addMaterial = value ?? 'Tembaga'),
              ),
              if (_addMaterial == 'Lainnya') ...[
                const SizedBox(height: USpace.md),
                UField(
                  controller: _addCustomMaterialController,
                  label: 'Nama Kategori Baru',
                  prefixIcon: Icons.create_new_folder_rounded,
                ),
              ],
              const SizedBox(height: USpace.md),
              UField(
                controller: _addGradeController,
                label: 'Nama Barang / Grade',
                prefixIcon: Icons.inventory_2_rounded,
              ),
              const SizedBox(height: USpace.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: UField(
                      controller: _addPriceController,
                      label: 'Harga Beli',
                      prefixIcon: Icons.payments_rounded,
                      prefixText: 'Rp ',
                      keyboard: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: USpace.sm + 2),
                  Expanded(
                    flex: 2,
                    child: UField(
                      controller: _addUnitController,
                      label: 'Satuan',
                      prefixIcon: Icons.straighten_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: USpace.md),
              UField(
                controller: _addNoteController,
                label: 'Catatan',
                hint: 'Opsional',
                prefixIcon: Icons.sticky_note_2_rounded,
              ),
              const SizedBox(height: USpace.md),
              USwitchRow(
                label: 'Aktif',
                caption: 'Tampil di daftar harga',
                icon: Icons.visibility_rounded,
                value: _addIsActive,
                onChanged: (value) => setState(() => _addIsActive = value),
              ),
              const SizedBox(height: USpace.lg),
              UPrimaryButton(
                label: 'Tambah Barang',
                icon: Icons.add_rounded,
                onPressed: _saving ? null : _saveAdd,
                loading: _saving,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _materialColor(String material) {
    switch (material) {
      case 'Tembaga':
        return UColors.bronze;
      case 'Kuningan':
        return const Color(0xFFB8860B);
      case 'Aluminium':
        return const Color(0xFF6B7280);
      case 'Stainless':
        return const Color(0xFF607D8B);
      case 'Timah & Aki':
        return const Color(0xFF6366F1);
      default:
        return UColors.primary;
    }
  }
}

// Baris status kecil: hasil muat/simpan terakhir.
class _StatusBar extends StatelessWidget {
  final String type;
  final String text;
  const _StatusBar({required this.type, required this.text});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (type) {
      'ok'  => (UColors.success, Icons.check_circle_rounded),
      'err' => (UColors.danger, Icons.error_rounded),
      'ld'  => (UColors.primary, Icons.sync_rounded),
      _     => (UColors.textSoft, Icons.info_rounded),
    };
    return Row(children: [
      const SizedBox(width: USpace.xs),
      Icon(icon, size: 15, color: color),
      const SizedBox(width: USpace.sm),
      Expanded(
        child: Text(text, style: UText.caption.copyWith(
            color: color, fontWeight: FontWeight.w700)),
      ),
    ]);
  }
}

class _MaterialGroup extends StatelessWidget {
  final String material;
  final List<Map<String, dynamic>> rows;
  final Color color;
  final String Function(double) formatPrice;
  final Future<void> Function(Map<String, dynamic>) onTap;

  const _MaterialGroup({
    required this.material,
    required this.rows,
    required this.color,
    required this.formatPrice,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: USpace.md),
    child: USectionCard(
      title: material,
      icon: Icons.category_rounded,
      iconColor: color,
      trailing: UBadge('${rows.length} barang', color: color),
      child: Column(children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: USpace.lg, color: UColors.divider),
          _row(row),
        ],
      ]),
    ),
  );

  Widget _row(Map<String, dynamic> row) {
    final price  = (row['price'] as num?)?.toDouble() ?? 0;
    final note   = (row['note'] ?? '').toString();
    final active = row['is_active'] == true;

    return UPressable(
      onTap: () => onTap(row),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              (row['grade'] ?? '-').toString(),
              style: UText.h5.copyWith(
                color: active ? UColors.textDark : UColors.textSoft,
                decoration: active ? null : TextDecoration.lineThrough,
              ),
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(note, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: UText.caption),
            ],
          ]),
        ),
        const SizedBox(width: USpace.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: UAmount(
                '${formatPrice(price)}${price > 0 ? '/${row['unit'] ?? 'kg'}' : ''}',
                size: 15,
                color: price > 0 ? UColors.primary : UColors.textSoft,
              ),
            ),
            const SizedBox(height: USpace.xs),
            UBadge(active ? 'Aktif' : 'Disembunyikan',
                color: active ? UColors.success : UColors.danger),
          ]),
        ),
        const SizedBox(width: USpace.xs),
        const Icon(Icons.chevron_right_rounded, size: 20, color: UColors.textLight),
      ]),
    );
  }
}

// ── Sheet preview + share sbg GAMBAR (RepaintBoundary → PNG → share
// sheet sistem, WhatsApp otomatis jadi salah satu pilihan & gambar
// bener2 nempel -- beda dgn link wa.me lama yg cuma bisa bawa teks). ──
class _PriceShareSheet extends StatefulWidget {
  final List<Map<String, dynamic>> rows;
  final String caption;
  final String dateLabel;
  final String Function(double) formatPrice;
  final Color Function(String) materialColor;

  const _PriceShareSheet({
    required this.rows,
    required this.caption,
    required this.dateLabel,
    required this.formatPrice,
    required this.materialColor,
  });

  @override
  State<_PriceShareSheet> createState() => _PriceShareSheetState();
}

class _PriceShareSheetState extends State<_PriceShareSheet> {
  final _boardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      await Future.delayed(const Duration(milliseconds: 100));
      final boundary = _boardKey.currentContext?.findRenderObject()
      as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/umgap_harga_beli.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        subject: 'Harga Beli Scrap UMGAP',
        text: widget.caption,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        uSnack(context, 'Gagal share: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return USheet(
      title: 'Preview Gambar',
      icon: Icons.image_rounded,
      footer: UPrimaryButton(
        label: 'Bagikan Gambar ke WhatsApp',
        icon: Icons.share_rounded,
        loading: _sharing,
        onPressed: _sharing ? null : _share,
      ),
      child: Center(
        child: RepaintBoundary(
          key: _boardKey,
          child: _PriceBoardCard(
            rows: widget.rows,
            dateLabel: widget.dateLabel,
            formatPrice: widget.formatPrice,
            materialColor: widget.materialColor,
          ),
        ),
      ),
    );
  }
}

class _PriceBoardCard extends StatelessWidget {
  final List<Map<String, dynamic>> rows;
  final String dateLabel;
  final String Function(double) formatPrice;
  final Color Function(String) materialColor;

  const _PriceBoardCard({
    required this.rows,
    required this.dateLabel,
    required this.formatPrice,
    required this.materialColor,
  });

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      final mat = (r['material'] ?? 'Lainnya').toString();
      grouped.putIfAbsent(mat, () => []).add(r);
    }

    return Container(
      width: 340,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: UColors.primary.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [UColors.primaryDark, UColors.primary, UColors.primaryMid],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💰 UPDATE HARGA BELI SCRAP',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        letterSpacing: 0.3)),
                const SizedBox(height: 4),
                Text(dateLabel,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: grouped.entries.map((entry) {
                final color = materialColor(entry.key);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle, color: color)),
                        const SizedBox(width: 6),
                        Text(entry.key,
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                color: color)),
                      ]),
                      const SizedBox(height: 6),
                      ...entry.value.map((r) {
                        final price = (r['price'] as num?)?.toDouble() ?? 0;
                        final unit =
                        ((r['unit'] ?? 'kg').toString()).trim().isEmpty
                            ? 'kg'
                            : r['unit'].toString();
                        final note = (r['note'] ?? '').toString().trim();
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                  child: Text(
                                      '${r['grade'] ?? '-'}${note.isEmpty ? '' : ' ($note)'}',
                                      style: const TextStyle(
                                          fontSize: 12, color: UColors.textDark))),
                              Text('${formatPrice(price)}/$unit',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: UColors.textDark)),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFFF4F7FF),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: const Text(
              'Tidak menerima barang yang bertentangan dengan hukum!',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10,
                  color: UColors.textMid,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}