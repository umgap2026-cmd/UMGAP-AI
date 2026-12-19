import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';
import 'finance_widgets.dart';
import 'invoice_print_page.dart';
import 'nota_history_page.dart';

// ════════════════════════════════════════════
//  Storage helpers — flutter_secure_storage (draft nota)
// ════════════════════════════════════════════
const _notaStorage = FlutterSecureStorage();

// ════════════════════════════════════════════
//  MODEL
// ════════════════════════════════════════════
class CartItem {
  final int    productId;
  final String productName;
  final int    price;
  final double qty;
  final bool   isReturn;
  final String? note;

  double get subtotal => price * qty;

  const CartItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.qty,
    this.isReturn = false,
    this.note,
  });

  CartItem copyWith({double? qty, int? price, bool? isReturn, String? note}) => CartItem(
    productId:   productId,
    productName: productName,
    price:       price ?? this.price,
    qty:         qty   ?? this.qty,
    isReturn:    isReturn ?? this.isReturn,
    note:        note ?? this.note,
  );
}

// ════════════════════════════════════════════
//  ADJUSTMENT — baris "Potongan & Biaya" (Diskon/DP/Ongkir).
//  Diskon & DP sama2 "potongan" (mode POTONGAN implisit, tidak
//  ada toggle Beban); cuma Ongkir yg bisa jadi Beban terpisah
//  (tercatat sbg pengeluaran, tidak mengurangi total nota).
// ════════════════════════════════════════════
class _AdjRow {
  String type;   // 'DISKON' | 'DP' | 'ONGKIR'
  String mode;   // 'BEBAN' | 'POTONGAN' -- cuma relevan utk ONGKIR
  final TextEditingController amountCtrl = TextEditingController();
  final TextEditingController categoryCtrl = TextEditingController();

  _AdjRow({this.type = 'DP', this.mode = 'BEBAN'});

  double get amount => double.tryParse(amountCtrl.text.trim()) ?? 0;

  void dispose() {
    amountCtrl.dispose();
    categoryCtrl.dispose();
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'amount': amount,
    if (type == 'ONGKIR') 'mode': mode,
    if (type == 'ONGKIR' && mode == 'BEBAN' && categoryCtrl.text.trim().isNotEmpty)
      'category': categoryCtrl.text.trim(),
  };
}

String _fmtQty(double q) {
  if (q == q.truncateToDouble()) return q.toInt().toString();
  // Buang nol berlebih di belakang koma (0.50 -> 0.5, bukan tetap 0.50).
  return q.toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String _fmtDatePretty(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String _rp(num v) {
  if (v == 0) return 'Rp -';
  final abs = v.abs();
  final neg = v < 0 ? '- ' : '';
  return '${neg}Rp ${abs.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
}

// ════════════════════════════════════════════
//  INVOICE PAGE
// ════════════════════════════════════════════
class InvoicePage extends StatefulWidget {
  final String?         initName;
  final String?         initPhone;
  final String?         initPayMethod;
  final String?         initNotes;
  final bool?           initIsPaid;
  final List<CartItem>? initCart;
  final int? editTxnId;

  const InvoicePage({
    super.key,
    this.initName,
    this.initPhone,
    this.initPayMethod,
    this.initNotes,
    this.initIsPaid,
    this.initCart,
    this.editTxnId,
  });

  @override
  State<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends State<InvoicePage> {
  bool _loading    = true;
  bool _submitting = false;
  bool get _isEditMode => widget.editTxnId != null;
  String _editInvoiceNo = '';
  bool _editReady  = false; // data nota yang diedit sudah masuk ke form
  bool _editFailed = false;

  // ── Mode: false = JUAL, true = BELI ──────────
  bool _isBeli = false;

  List<dynamic> _materials = [];
  int?          _selId;

  final _qtyCtrl   = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();
  final _itemNoteCtrl = TextEditingController();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _notesCtrl;
  final _nameFocus = FocusNode();

  late String       _payMethod;
  late bool         _isPaid;
  late List<CartItem> _cart;
  bool _addAsReturn = false;

  // ── Potongan & Biaya (DP/Ongkir) — kedua mode ──
  final List<_AdjRow> _adjustments = [];

  // ── Saldo hutang/piutang pihak (dipakai sbg DP) ──
  double  _creditAvailable = 0;
  String? _creditPartyName;
  final _creditCtrl = TextEditingController();
  bool    _creditChecking = false;
  double get _creditApplied => _creditCtrl.text.trim().isEmpty
      ? 0 : (double.tryParse(_creditCtrl.text.trim()) ?? 0);

  // ── Daftar saldo terbuka (chip "klik utk pilih", proaktif) ──
  List<Map<String, dynamic>> _partyBalances = [];
  bool _loadingBalances = false;

  // ── Tanggal nota (opsional, manual) ──
  bool      _autoDate   = true;
  DateTime? _manualDate;

  // Warna penanda mode: biru = jual, teal = beli
  Color get _accent => _isBeli ? UColors.teal : UColors.primary;

  @override
  void initState() {
    super.initState();
    _nameCtrl  = TextEditingController(text: widget.initName  ?? '');
    _phoneCtrl = TextEditingController(text: widget.initPhone ?? '');
    _notesCtrl = TextEditingController(text: widget.initNotes ?? '');
    _payMethod = widget.initPayMethod ?? 'CASH';
    _isPaid    = widget.initIsPaid   ?? true;
    _cart      = List<CartItem>.from(widget.initCart ?? []);

    _qtyCtrl.addListener(  () => setState(() {}));
    _priceCtrl.addListener(() => setState(() {}));

    // Auto-save draft setiap field berubah
    _nameCtrl.addListener(_saveDraft);
    _phoneCtrl.addListener(_saveDraft);
    _notesCtrl.addListener(_saveDraft);

    // Cek saldo hutang/piutang pihak begitu nama selesai diisi
    _nameFocus.addListener(() {
      if (!_nameFocus.hasFocus) _checkPartyCredit();
    });

    // Load materials, lalu: mode edit → tarik data nota; else cek draft
    // lokal (hanya jika bukan dari initCart).
    _loadMaterials().then((_) {
      if (_isEditMode) {
        _loadEditData();
      } else if (widget.initCart == null || widget.initCart!.isEmpty) {
        _loadDraft();
      }
    });
    if (!_isEditMode) _loadPartyBalances();
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();  _priceCtrl.dispose(); _itemNoteCtrl.dispose();
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _nameFocus.dispose();
    _notesCtrl.dispose(); _creditCtrl.dispose();
    for (final a in _adjustments) {
      a.dispose();
    }
    super.dispose();
  }

  void _switchMode(bool toBeli) {
    // Jenis nota (Jual/Beli) tidak bisa diubah saat edit -- sudah ditentukan
    // sejak nota dibuat.
    if (_isEditMode) return;
    if (_isBeli == toBeli) return;
    setState(() => _isBeli = toBeli);
    // Reset keranjang saat ganti mode (harga beli ≠ harga jual)
    if (_cart.isNotEmpty) {
      uSnack(context, 'Mode diganti, keranjang direset');
      setState(() {
        _cart.clear();
        _priceCtrl.clear();
        _qtyCtrl.text = '1';
        _addAsReturn = false;
      });
      _saveDraft();
    }
    // Diskon cuma tersedia utk mode Jual (Ringkasan Pembayaran tidak
    // ditampilkan sama sekali di mode Beli) -- baris tipe DISKON yg
    // tersisa dari mode Jual sebelumnya harus dibuang, bukan cuma
    // disembunyikan, supaya dropdown tipe (yg tidak lagi menawarkan
    // DISKON di mode Beli) tidak macet krn value tidak ada di items.
    if (toBeli) {
      setState(() {
        _adjustments.removeWhere((a) {
          if (a.type == 'DISKON') { a.dispose(); return true; }
          return false;
        });
      });
    }
    // Arah saldo (HUTANG/PIUTANG) berbeda per mode -- cek ulang.
    _checkPartyCredit();
    _loadPartyBalances();
  }

  // ── Cek saldo hutang/piutang pihak (dipakai sbg DP) ──
  // Mode Jual → cek HUTANG (saldo customer di kita). Mode Beli → cek
  // PIUTANG (saldo kita di supplier). Mirror invoice_form.html:1662-1666.
  Future<void> _checkPartyCredit() async {
    final party = _nameCtrl.text.trim();
    if (party.isEmpty) {
      if (mounted) setState(() { _creditAvailable = 0; _creditPartyName = null; _creditCtrl.clear(); });
      return;
    }
    setState(() => _creditChecking = true);
    try {
      final res = await ApiService.financeCheckPartyCredit(
        partyName: party,
        creditType: _isBeli ? 'PIUTANG' : 'HUTANG',
      );
      if (!mounted) return;
      final avail = (res['available'] as num?)?.toDouble() ?? 0;
      setState(() {
        _creditAvailable = avail;
        _creditPartyName = avail > 0 ? party : null;
        if (avail <= 0) _creditCtrl.clear();
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _creditChecking = false);
    }
  }

  // ── Daftar saldo terbuka (proaktif, tampil sbg chip klik) ──
  // Mode Jual → HUTANG (titipan dana orang lain ke kita). Mode Beli →
  // PIUTANG (saldo kita di supplier). Mirror open_hutang/open_piutang di
  // invoice_form.html web.
  Future<void> _loadPartyBalances() async {
    setState(() => _loadingBalances = true);
    try {
      // Tidak difilter by reason -- tampilkan SEMUA saldo terbuka (spt di
      // Finance), krn saldo lama/manual sblm kolom `reason` ada belum tentu
      // ke-tag 'TITIP_DANA' oleh backfill, jangan sampai hilang dari daftar.
      final list = await ApiService.financeListPartyBalances(
        creditType: _isBeli ? 'PIUTANG' : 'HUTANG',
      );
      if (!mounted) return;
      setState(() => _partyBalances = List<Map<String, dynamic>>.from(list));
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingBalances = false);
    }
  }

  // ── Riwayat nama (semua pihak yg pernah dipakai) + search ──
  List<String>? _partyNamesCache;

  Future<void> _pickFromPartyHistory() async {
    try {
      _partyNamesCache ??= (await ApiService.financeListPartyNames())
          .map((e) => '$e').toList();
    } catch (e) {
      if (mounted) uSnack(context, 'Gagal memuat riwayat nama: ${uErrorText(e)}', isError: true);
      return;
    }
    if (!mounted) return;
    final picked = await uShowNamePicker(context,
        title: 'Riwayat Nama', names: _partyNamesCache!,
        allLabel: 'Ketik nama baru');
    if (picked != null && picked.isNotEmpty) {
      setState(() => _nameCtrl.text = picked);
      _checkPartyCredit();
    }
  }

  void _pickPartyBalance(String name) {
    setState(() => _nameCtrl.text = name);
    _checkPartyCredit();
  }

  // ══════════════════════════════════════════════
  //  DRAFT — Auto-save & restore
  // ══════════════════════════════════════════════
  static const _kDraft = 'invoice_draft_v1';

  // ── Snapshot form saat ini (dipakai draft lokal MAUPUN draft
  //  bersama server) ──
  Map<String, dynamic> _buildDraftSnapshot() => {
    'name':    _nameCtrl.text,
    'phone':   _phoneCtrl.text,
    'notes':   _notesCtrl.text,
    'pay':     _payMethod,
    'isPaid':  _isPaid,
    'isBeli':  _isBeli,
    'savedAt': DateTime.now().toIso8601String(),
    'cart':    _cart.map((c) => {
      'id':       c.productId,
      'name':     c.productName,
      'price':    c.price,
      'qty':      c.qty,
      'isReturn': c.isReturn,
      'note':     c.note,
    }).toList(),
    'adjustments': _adjustments.map((a) => {
      'type': a.type, 'mode': a.mode,
      'amount': a.amountCtrl.text, 'category': a.categoryCtrl.text,
    }).toList(),
    'creditApplied': _creditCtrl.text,
    'autoDate': _autoDate,
    'manualDate': _manualDate?.toIso8601String(),
  };

  // ── Terapkan snapshot draft (lokal ATAU dari server) ke form ──
  void _applyDraftSnapshot(Map<String, dynamic> d) {
    final cartData = d['cart'] as List? ?? [];
    final draftCart = cartData.map((i) => CartItem(
      productId:   ((i['id'] as num?) ?? 0).toInt(),
      productName: i['name'] as String? ?? '-',
      price:       ((i['price'] as num?) ?? 0).toInt(),
      qty:         ((i['qty'] as num?) ?? 0).toDouble(),
      isReturn:    i['isReturn'] == true,
      note:        (i['note'] as String?)?.isNotEmpty == true ? i['note'] as String : null,
    )).toList();

    final adjData = d['adjustments'] as List? ?? [];
    final draftAdjustments = adjData.map((a) {
      final row = _AdjRow(
        type: (a['type'] as String?) ?? 'DP',
        mode: (a['mode'] as String?) ?? 'BEBAN',
      );
      row.amountCtrl.text = (a['amount'] as String?) ?? '';
      row.categoryCtrl.text = (a['category'] as String?) ?? '';
      return row;
    }).toList();

    setState(() {
      _nameCtrl.text  = d['name']  ?? '';
      _phoneCtrl.text = d['phone'] ?? '';
      _notesCtrl.text = d['notes'] ?? '';
      _payMethod      = d['pay']   ?? 'CASH';
      _isPaid         = d['isPaid'] ?? true;
      final isBeli    = d['isBeli'] ?? false;
      _isBeli         = isBeli;
      _cart           = draftCart;
      for (final a in _adjustments) {
        a.dispose();
      }
      _adjustments..clear()..addAll(draftAdjustments);
      _creditCtrl.text = (d['creditApplied'] as String?) ?? '';
      _autoDate   = d['autoDate'] as bool? ?? true;
      final md    = d['manualDate'] as String?;
      _manualDate = (md != null && md.isNotEmpty) ? DateTime.tryParse(md) : null;
    });
    _checkPartyCredit();
  }

  // ── Mode edit: tarik data nota yg sudah tersimpan lalu isi form ──
  // (tanggal & pakai-saldo TIDAK bisa diubah lewat edit, sama spt web --
  // adjustments DP/Ongkir disintesis dari dp_amount/ongkir_potongan_amount
  // krn rincian per-baris aslinya tidak disimpan terpisah, sama persis
  // pola invoice_form.html:530-536.)
  Future<void> _loadEditData() async {
    try {
      final res = await ApiService.invoiceFullDetail(widget.editTxnId!);
      final invoice = Map<String, dynamic>.from(res['invoice'] ?? {});
      final items = List<dynamic>.from(res['items'] ?? []);
      final isBeli = '${invoice['nota_type'] ?? 'JUAL'}' == 'BELI';

      final cart = items.map((it) {
        final m = Map<String, dynamic>.from(it);
        final note = '${m['note'] ?? ''}';
        return {
          'id':       m['material_id'],
          'name':     m['product_name'] ?? '-',
          'price':    m['price'],
          'qty':      m['qty'],
          'isReturn': m['is_return'] == true,
          'note':     note.isNotEmpty ? note : null,
        };
      }).toList();

      final dpAmount    = (invoice['dp_amount'] as num?)?.toDouble() ?? 0;
      final ongkirPotongan = (invoice['ongkir_potongan_amount'] as num?)?.toDouble() ?? 0;
      final adjustments = [
        if (dpAmount > 0)
          {'type': 'DP', 'mode': 'BEBAN', 'amount': dpAmount.toStringAsFixed(0), 'category': ''},
        if (ongkirPotongan > 0)
          {'type': 'ONGKIR', 'mode': 'POTONGAN', 'amount': ongkirPotongan.toStringAsFixed(0), 'category': ''},
      ];

      if (!mounted) return;
      setState(() => _editInvoiceNo = '${invoice['invoice_no'] ?? ''}');
      _applyDraftSnapshot({
        'name':    invoice['customer_name'] ?? '',
        'phone':   invoice['customer_phone'] ?? '',
        'notes':   invoice['notes'] ?? '',
        'pay':     invoice['payment_method'] ?? 'CASH',
        'isPaid':  invoice['is_paid'] ?? true,
        'isBeli':  isBeli,
        'cart':    cart,
        'adjustments': adjustments,
        'creditApplied': '',
        'autoDate': true,
        'manualDate': null,
      });
      setState(() { _editReady = true; _editFailed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => _editFailed = true);
      uSnack(context, 'Gagal memuat data nota: ${uErrorText(e)}', isError: true);
    }
  }

  Future<void> _saveDraft() async {
    // Mode edit tidak ikut nimpa draft nota-baru yg mgkn sedang tersimpan
    if (_isEditMode) return;
    // Tidak perlu simpan kalau kosong
    if (_cart.isEmpty &&
        _nameCtrl.text.isEmpty &&
        _phoneCtrl.text.isEmpty) {
      await _notaStorage.delete(key: _kDraft);
      return;
    }
    try {
      await _notaStorage.write(
          key: _kDraft, value: jsonEncode(_buildDraftSnapshot()));
    } catch (_) {}
  }

  // ── Simpan sbg Draft Bersama (server, kelihatan semua admin) ──
  Future<void> _saveSharedDraft() async {
    if (_cart.isEmpty) {
      uSnack(context, 'Keranjang masih kosong', isError: true); return;
    }
    final nameCtrl = TextEditingController(
        text: _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => UDialog(
        icon: Icons.folder_shared_rounded,
        iconColor: _accent,
        title: 'Simpan Draft Bersama',
        message: 'Draft ini bisa dilihat dan dilanjutkan oleh semua admin.',
        content: UField(
          controller: nameCtrl,
          label: 'Nama draft (opsional)',
          hint: 'Kosongkan untuk nama otomatis',
          prefixIcon: Icons.label_rounded,
        ),
        actions: [
          USecondaryButton(label: 'Batal', height: 46, color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx, false)),
          UPrimaryButton(label: 'Simpan', height: 46, color: _accent,
              onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ApiService.financeSaveNotaDraft(
        notaType: _isBeli ? 'BELI' : 'JUAL',
        draftName: nameCtrl.text.trim(),
        formData: _buildDraftSnapshot(),
      );
      if (mounted) uSnack(context, 'Draft tersimpan, bisa dilihat semua admin');
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  // ── Buka daftar Draft Bersama (dari server, semua admin) ──
  Future<void> _openSharedDrafts() async {
    final formData = await uShowSheet<Map<String, dynamic>>(
        context, (_) => const _SharedDraftsSheet());
    if (formData != null && mounted) _applyDraftSnapshot(formData);
  }

  Future<void> _loadDraft() async {
    try {
      final raw = await _notaStorage.read(key: _kDraft);
      if (raw == null || raw.isEmpty || !mounted) return;

      final d = jsonDecode(raw) as Map<String, dynamic>;
      final cartData = d['cart'] as List? ?? [];
      if (cartData.isEmpty && (d['name'] ?? '').toString().isEmpty) return;

      final draftCartLen = cartData.length;

      final savedAt = DateTime.tryParse(d['savedAt'] ?? '');
      final timeStr = savedAt != null
          ? '${savedAt.day}/${savedAt.month} '
          '${savedAt.hour.toString().padLeft(2,'0')}:'
          '${savedAt.minute.toString().padLeft(2,'0')}'
          : '';

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => UDialog(
          icon: Icons.restore_rounded,
          title: 'Ada Draft Tersimpan',
          message: 'Nota belum selesai${timeStr.isNotEmpty ? ' dari $timeStr' : ''}: '
              '$draftCartLen barang'
              '${(d['name'] ?? '').toString().isNotEmpty ? ' untuk ${d['name']}' : ''}. '
              'Lanjut dari draft atau buat nota baru?',
          actions: [
            USecondaryButton(
              label: 'Buang', height: 46, color: UColors.danger,
              onPressed: () async {
                await _clearDraft();
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            UPrimaryButton(
              label: 'Lanjut Draft', height: 46,
              onPressed: () {
                Navigator.pop(ctx);
                _applyDraftSnapshot(d);
              },
            ),
          ],
        ),
      );
    } catch (_) {
      await _clearDraft();
    }
  }

  Future<void> _clearDraft() async {
    try { await _notaStorage.delete(key: _kDraft); } catch (_) {}
  }

  // ── Load materials ─────────────────────────────
  Future<void> _loadMaterials() async {
    // Cache dulu — tampil instant
    final cached = await CacheService.get(CacheService.kMaterials);
    if (cached != null && mounted) {
      final mats = List<dynamic>.from(cached['materials'] ?? []);
      if (mats.isNotEmpty) {
        setState(() { _materials = mats; _loading = false; });
      }
    }
    // Background refresh
    try {
      final data = await ApiService.financeGetMaterials();
      if (!mounted) return;

      List<dynamic> mats = [];
      if (data['materials'] != null) {
        mats = List<dynamic>.from(data['materials']);
      } else if (data['items'] != null) {
        mats = List<dynamic>.from(data['items']);
      } else if (data['data'] != null) {
        mats = List<dynamic>.from(data['data']);
      }

      if (mats.isEmpty && _materials.isEmpty) {
        throw 'Tidak ada data barang di gudang';
      }

      await CacheService.set(CacheService.kMaterials, data);
      setState(() { _materials = mats; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (_materials.isEmpty) {
        uSnack(context, 'Gagal memuat barang: ${uErrorText(e)}', isError: true);
      }
    }
  }

  // ── Modal pencarian barang (search + kategori + HPP) ──
  // Meniru pola LOV di web (templates/invoice_form.html): search nama +
  // chip kategori, tiap baris tampilkan stok & HPP supaya admin tidak
  // salah pilih barang di gudang yang isinya banyak jenis.
  Future<void> _showMaterialPicker() async {
    final id = await uShowSheet<int>(context, (_) => _MaterialPickerSheet(
        materials: _materials, isBeli: _isBeli, selectedId: _selId));
    if (id != null && mounted) setState(() => _selId = id);
  }

  // ── Helpers ────────────────────────────────────
  Map<String, dynamic>? get _selMat {
    if (_selId == null || _materials.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(_materials.firstWhere((m) {
        final mId = int.tryParse('${m['id']}') ?? m['id'];
        return mId == _selId || mId.toString() == _selId.toString();
      }));
    } catch (_) { return null; }
  }

  int    get _manualPrice => int.tryParse(
      _priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  double get _previewQty  => double.tryParse(_qtyCtrl.text.trim()) ?? 0;
  // Stok barang yg sedang dipilih (di list materials, disinkronkan tiap
  // kali _addStockForSelected() berhasil, tanpa perlu reload seluruh list).
  double get _selStock => double.tryParse(
      '${_selMat?['qty_kg'] ?? _selMat?['stock'] ?? 0}') ?? 0.0;
  // Arah stok berkurang: JUAL normal, atau BELI yg ditandai "barang balik"
  // (kita jual balik ke pemasok) -- sama seperti aturan warna stok di
  // picker (baris ~867-869).
  bool get _isStockDecreasing => _isBeli == _addAsReturn;
  // Label barang arah-kebalik dinilai dari arah EKONOMI sebenarnya (spt di
  // hasil cetak nota) -- di nota Jual, barang arah-kebalik itu kita BELI
  // dari customer; di nota Beli, itu kita JUAL ke pemasok. Beda dari
  // "barang balik" (kotoran/susutan), jangan dipakai istilah yg sama.
  String get _reverseLabel => _isBeli ? 'Jual' : 'Beli';
  bool get _showStockWarning  =>
      _selMat != null && _isStockDecreasing && _previewQty > _selStock;
  double get _previewSub  => _manualPrice * _previewQty;
  double get _subtotal    =>
      _cart.where((c) => !c.isReturn).fold(0.0, (s, c) => s + c.subtotal);
  double get _revSubtotal =>
      _cart.where((c) => c.isReturn).fold(0.0, (s, c) => s + c.subtotal);
  // ── Potongan & Biaya (Diskon/DP/Ongkir) ──
  double get _adjDiskonTotal => _adjustments
      .where((a) => a.type == 'DISKON').fold(0.0, (s, a) => s + a.amount);
  double get _adjDpTotal => _adjustments
      .where((a) => a.type == 'DP').fold(0.0, (s, a) => s + a.amount);
  double get _adjOngkirPotongan => _adjustments
      .where((a) => a.type == 'ONGKIR' && a.mode == 'POTONGAN')
      .fold(0.0, (s, a) => s + a.amount);
  double get _adjOngkirBeban => _adjustments
      .where((a) => a.type == 'ONGKIR' && a.mode == 'BEBAN')
      .fold(0.0, (s, a) => s + a.amount);
  // Total sebelum saldo dipotong (dipakai buat batas atas input saldo)
  double get _rawTotal =>
      (_subtotal - _adjDiskonTotal - _revSubtotal - _adjDpTotal - _adjOngkirPotongan)
          .clamp(0, double.infinity);
  double get _total       =>
      (_rawTotal - _creditApplied).clamp(0, double.infinity);
  // "YYYY-MM-DD" kalau diatur manual, null = otomatis hari ini
  String? get _notaDateStr => (!_autoDate && _manualDate != null)
      ? '${_manualDate!.year.toString().padLeft(4,'0')}-'
        '${_manualDate!.month.toString().padLeft(2,'0')}-'
        '${_manualDate!.day.toString().padLeft(2,'0')}'
      : null;
  // Tanggal SEBENARNYA nota ini -- dipakai layar cetak (InvoicePrintPage)
  // supaya kalau tanggalnya diatur manual, hasil cetak ikut tanggal itu
  // (bukan selalu "hari ini"). Jam/menit/detik tetap ikut waktu SEKARANG
  // (sama spt aturan backend _resolve_nota_datetime -- cuma tanggalnya
  // yg diganti kalau diisi manual).
  DateTime get _effectiveCreatedAt {
    final now = DateTime.now();
    if (_autoDate || _manualDate == null) return now;
    return DateTime(_manualDate!.year, _manualDate!.month, _manualDate!.day,
        now.hour, now.minute, now.second);
  }

  // ── Kontak ─────────────────────────────────────
  Future<void> _pickContact() async {
    try {
      if (!await FlutterContacts.requestPermission(readonly: true)) {
        if (!mounted) return;
        uSnack(context, 'Izin kontak ditolak', isError: true);
        return;
      }
      final contact = await FlutterContacts.openExternalPick();
      if (contact == null || !mounted) return;
      final full = await FlutterContacts.getContact(contact.id,
          withProperties: true);
      if (full == null || !mounted) return;
      final phone = full.phones.isNotEmpty
          ? full.phones.first.number.replaceAll(RegExp(r'[^\d+]'), '') : '';
      setState(() {
        if (_nameCtrl.text.isEmpty && full.displayName.isNotEmpty) {
          _nameCtrl.text = full.displayName;
        }
        if (phone.isNotEmpty) _phoneCtrl.text = phone;
      });
    } catch (_) { await _inputContactManual(); }
  }

  Future<void> _inputContactManual() async {
    final nC = TextEditingController(text: _nameCtrl.text);
    final pC = TextEditingController(text: _phoneCtrl.text);
    await uShowSheet(context, (ctx) => USheet(
      title: _isBeli ? 'Info Supplier' : 'Info Customer',
      subtitle: 'Isi nama dan nomor HP secara manual',
      icon: _isBeli ? Icons.store_rounded : Icons.person_rounded,
      iconColor: _accent,
      footer: UPrimaryButton(
        label: 'Simpan',
        icon: Icons.check_rounded,
        color: _accent,
        onPressed: () {
          setState(() {
            _nameCtrl.text  = nC.text.trim();
            _phoneCtrl.text = pC.text.trim();
          });
          Navigator.pop(ctx);
        },
      ),
      child: Column(children: [
        UField(
          controller: nC,
          label: _isBeli ? 'Nama Supplier' : 'Nama Customer',
          prefixIcon: Icons.person_rounded,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: pC,
          label: 'No. HP',
          hint: '08xxxxxxxxxx',
          prefixIcon: Icons.phone_rounded,
          keyboard: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ]),
    ));
  }

  // ── Tambah Barang Baru ke Gudang ───────────────
  Future<void> _addNewMaterial() async {
    final nameCtrl  = TextEditingController();
    final unitCtrl  = TextEditingController(text: 'kg');
    final qtyCtrl   = TextEditingController();
    final priceCtrl = TextEditingController();

    var saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) => USheet(
      title: 'Tambah Barang Baru',
      subtitle: 'Langsung masuk ke stok gudang',
      icon: Icons.add_box_rounded,
      iconColor: _accent,
      footer: UPrimaryButton(
        label: 'Simpan & Pilih Barang',
        icon: Icons.save_rounded,
        color: _accent,
        loading: saving,
        onPressed: saving ? null : () async {
          final name  = nameCtrl.text.trim();
          final unit  = unitCtrl.text.trim().isEmpty
              ? 'kg' : unitCtrl.text.trim();
          final qty   = double.tryParse(qtyCtrl.text.trim()) ?? 0;
          final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
          if (name.isEmpty) {
            uSnack(context, 'Nama barang wajib diisi', isError: true);
            return;
          }
          if (qty > 0 && price <= 0) {
            uSnack(context,
                'Harga beli wajib diisi jika ada stok awal',
                isError: true);
            return;
          }
          setS(() => saving = true);
          try {
            final result = await ApiService.financeAddMaterial(
              name: name, unit: unit,
              initQty: qty, initPrice: price,
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) {
              uSnack(context, 'Barang "$name" ditambahkan ke gudang');
              // Reload materials dan auto-pilih barang baru
              await _loadMaterials();
              final newId = result['material_id'] as int?;
              if (newId != null && mounted) {
                setState(() => _selId = newId);
                // Auto-isi harga jika ada
                if (price > 0 && _priceCtrl.text.isEmpty) {
                  _priceCtrl.text = '$price';
                }
              }
            }
          } catch (e) {
            if (mounted) uSnack(context, e.toString(), isError: true);
            if (ctx.mounted) setS(() => saving = false);
          }
        },
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UField(
          controller: nameCtrl,
          label: 'Nama Barang *',
          hint: 'Contoh: BC, TM, Ayam KW1',
          prefixIcon: Icons.label_rounded,
          autofocus: true,
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: unitCtrl,
          label: 'Satuan',
          hint: 'kg / liter / pcs',
          prefixIcon: Icons.straighten_rounded,
        ),
        const SizedBox(height: USpace.lg),
        const UFieldLabel('Stok awal (opsional)'),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: UField(
            controller: qtyCtrl,
            label: 'Jumlah Awal',
            hint: '0',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          )),
          const SizedBox(width: USpace.md),
          Expanded(child: UField(
            controller: priceCtrl,
            label: _isBeli ? 'Harga Beli/kg' : 'HPP/kg',
            hint: '0',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          )),
        ]),
      ]),
    )));
  }

  // ── Tambah Stok barang yang sedang dipilih (qty > stok tersedia) ──
  Future<void> _addStockForSelected() async {
    final mat = _selMat;
    if (mat == null) return;
    final materialId = int.tryParse('${mat['id']}') ?? 0;
    final matName = '${mat['name'] ?? mat['material_name'] ?? 'Barang'}';
    final avgCost = double.tryParse('${mat['avg_cost_per_kg'] ?? 0}') ?? 0.0;

    final qtyCtrl = TextEditingController();
    final priceCtrl = TextEditingController(
        text: avgCost > 0 ? avgCost.toStringAsFixed(0) : '');

    var saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) => USheet(
      title: 'Tambah Stok $matName',
      subtitle: 'Jumlah di nota melebihi stok yang tersedia',
      icon: Icons.inventory_2_rounded,
      iconColor: UColors.warning,
      footer: UPrimaryButton(
        label: 'Tambah Stok Sekarang',
        icon: Icons.save_rounded,
        color: _accent,
        loading: saving,
        onPressed: saving ? null : () async {
          final qty   = double.tryParse(qtyCtrl.text.trim()) ?? 0;
          final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
          if (qty <= 0) {
            uSnack(context, 'Jumlah tambahan harus lebih dari 0',
                isError: true);
            return;
          }
          if (price <= 0) {
            uSnack(context, 'Harga/biaya per kg wajib diisi',
                isError: true);
            return;
          }
          setS(() => saving = true);
          try {
            final result = await ApiService.financeAddMaterialStock(
              materialId: materialId, qty: qty, price: price,
              note: 'Tambah stok saat buat nota',
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) {
              setState(() {
                final idx = _materials.indexWhere((m) =>
                    (int.tryParse('${m['id']}') ?? -1) == materialId);
                if (idx >= 0) {
                  _materials[idx] = {
                    ..._materials[idx],
                    'qty_kg': result['qty_kg'],
                    'avg_cost_per_kg': result['avg_cost_per_kg'],
                  };
                }
              });
              uSnack(context, 'Stok "$matName" berhasil ditambah');
            }
          } catch (e) {
            if (mounted) uSnack(context, e.toString(), isError: true);
            if (ctx.mounted) setS(() => saving = false);
          }
        },
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: UField(
          controller: qtyCtrl,
          label: 'Jumlah Tambahan *',
          hint: '0',
          autofocus: true,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        )),
        const SizedBox(width: USpace.md),
        Expanded(child: UField(
          controller: priceCtrl,
          label: 'Harga/Biaya per kg *',
          hint: '0',
          prefixText: 'Rp ',
          keyboard: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        )),
      ]),
    )));
  }

  // ── Pengaturan Nota ────────────────────────────
  Future<void> _openNotaSettings() async {
    await uShowSheet(context, (_) => const _NotaSettingsSheet());
  }

  // ── Tambah ke keranjang ────────────────────────
  void _addToCart() {
    if (_selMat == null) {
      uSnack(context, 'Pilih barang dulu', isError: true); return;
    }
    if (_previewQty <= 0) {
      uSnack(context, 'Qty harus lebih dari 0', isError: true); return;
    }
    if (_manualPrice <= 0) {
      uSnack(context,
          _isBeli ? 'Masukkan harga beli dulu' : 'Masukkan harga jual dulu',
          isError: true);
      return;
    }
    setState(() {
      final id  = int.tryParse('${_selMat!['id']}') ?? 0;
      final note = _itemNoteCtrl.text.trim();
      // Item dgn catatan tidak digabung ke baris lain spy catatannya
      // tetap jelas per baris (bukan tercampur ke qty gabungan).
      final idx = note.isEmpty ? _cart.indexWhere(
              (c) => c.productId == id && c.price == _manualPrice
                  && c.isReturn == _addAsReturn && (c.note ?? '').isEmpty) : -1;
      if (idx >= 0) {
        _cart[idx] = _cart[idx].copyWith(qty: _cart[idx].qty + _previewQty);
      } else {
        _cart.add(CartItem(
          productId:   id,
          productName:
          '${_selMat!['name'] ?? _selMat!['material_name'] ?? 'Barang'}',
          price:       _manualPrice,
          qty:         _previewQty,
          isReturn:    _addAsReturn,
          note:        note.isEmpty ? null : note,
        ));
      }
      _qtyCtrl.text = '1';
      _priceCtrl.clear();
      _itemNoteCtrl.clear();
      _addAsReturn = false;
    });
    _saveDraft();
  }

  // ── Edit item ──────────────────────────────────
  Future<void> _editItem(int idx) async {
    final qC = TextEditingController(text: _fmtQty(_cart[idx].qty));
    final pC = TextEditingController(text: '${_cart[idx].price}');
    final nC = TextEditingController(text: _cart[idx].note ?? '');
    final ok = await uShowSheet<bool>(context, (ctx) => USheet(
      title: _cart[idx].productName,
      subtitle: 'Isi jumlah 0 untuk menghapus barang ini',
      icon: Icons.edit_rounded,
      iconColor: _accent,
      footer: UPrimaryButton(
        label: 'Simpan Perubahan', icon: Icons.check_rounded, color: _accent,
        onPressed: () => Navigator.pop(ctx, true),
      ),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(flex: 2, child: UField(
            controller: qC,
            label: 'Jumlah (kg)',
            autofocus: true,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          )),
          const SizedBox(width: USpace.md),
          Expanded(flex: 3, child: UField(
            controller: pC,
            label: _isBeli ? 'Harga Beli/kg' : 'Harga Jual/kg',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          )),
        ]),
        const SizedBox(height: USpace.md),
        UField(
          controller: nC,
          label: 'Catatan barang (opsional)',
          prefixIcon: Icons.notes_rounded,
        ),
      ]),
    ));
    if (!mounted || ok != true) return;
    final q = double.tryParse(qC.text.trim()) ?? 0;
    final p = int.tryParse(pC.text.trim()) ?? 0;
    final n = nC.text.trim();
    setState(() {
      if (q <= 0) {
        _cart.removeAt(idx);
      } else {
        _cart[idx] = _cart[idx].copyWith(
          qty: q, price: p > 0 ? p : null, note: n.isEmpty ? null : n);
      }
    });
    _saveDraft();
  }

  // ── Payload helpers (dipakai submit & preview) ──
  List<Map<String, dynamic>> _buildItemsPayload() => _cart.map((c) => {
    'material_id': c.productId,
    'qty':         c.qty,
    'price':       c.price,
    'note':        c.note ?? '',
    'is_return':   c.isReturn,
  }).toList();

  // Cuma tipe DP/ONGKIR yg dikirim lewat payload "adjustments" -- DISKON
  // dikirim lewat field "discount" polos (lihat _adjDiskonTotal), sesuai
  // kontrak backend create_fin_invoice/create_fin_purchase_invoice yg
  // sudah ada (discount + adjustments terpisah, TIDAK diubah).
  List<Map<String, dynamic>> _buildAdjustmentsPayload() => _adjustments
      .where((a) => a.amount > 0 && a.type != 'DISKON')
      .map((a) => a.toJson())
      .toList();

  void _resetFormAfterSubmit() {
    for (final a in _adjustments) {
      a.dispose();
    }
    _cart.clear(); _nameCtrl.clear(); _phoneCtrl.clear();
    _notesCtrl.clear();
    _payMethod = 'CASH'; _isPaid = true; _submitting = false;
    _priceCtrl.clear(); _itemNoteCtrl.clear();
    _qtyCtrl.text = '1'; _selId = null; _addAsReturn = false;
    _adjustments.clear();
    _creditCtrl.clear(); _creditAvailable = 0; _creditPartyName = null;
    _autoDate = true; _manualDate = null;
  }

  Future<bool> _confirmSubmit({
    required String title, required String content,
    required String btnLabel, required Color color, required IconData icon,
  }) => uConfirm(context, title: title, message: content,
      confirmLabel: btnLabel, color: color, icon: icon);

  // ══════════════════════════════════════════════
  //  SUBMIT JUAL → langsung simpan ke database, baru
  //  pindah ke halaman cetak (nota sudah tersimpan).
  // ══════════════════════════════════════════════
  Future<void> _submitJual() async {
    if (_cart.isEmpty) {
      uSnack(context, 'Keranjang masih kosong', isError: true); return;
    }
    if (_nameCtrl.text.trim().isEmpty) {
      uSnack(context, 'Nama customer wajib diisi', isError: true); return;
    }
    final name = _nameCtrl.text.trim();
    final ok = await _confirmSubmit(
      title: 'Buat & Simpan Nota?',
      content: 'Nota penjualan untuk "$name" sebesar ${_rp(_total)} '
          'akan langsung tersimpan ke laporan keuangan.',
      btnLabel: 'Buat Nota', color: _accent,
      icon: Icons.receipt_long_rounded,
    );
    if (!ok || !mounted) return;

    setState(() => _submitting = true);
    final snap   = List<CartItem>.from(_cart);
    final phone  = _phoneCtrl.text.trim();
    final pay    = _payMethod;
    final notes  = _notesCtrl.text.trim();
    final disc   = _adjDiskonTotal + _adjDpTotal + _adjOngkirPotongan + _creditApplied;
    final sub    = _subtotal;
    final revSub = _revSubtotal;
    final total  = _total;
    final paid   = _isPaid;
    final createdAt = _effectiveCreatedAt;

    try {
      final result = await ApiService.financeCreateInvoice(
        header: {
          'customer_name':  name,
          'customer_phone': phone,
          'payment_method': pay,
          'notes':          notes,
          'discount':       _adjDiskonTotal,
          'is_paid':        paid ? '1' : '0',
          'adjustments':    _buildAdjustmentsPayload(),
          'credit_applied': _creditApplied,
          'nota_date':      _notaDateStr,
        },
        items: _buildItemsPayload(),
      );
      await _clearDraft();
      if (!mounted) return;
      setState(_resetFormAfterSubmit);

      if (!context.mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => InvoicePrintPage(
          invoiceId:     result['invoice_id'],
          invoiceNo:     '${result['invoice_no'] ?? ''}',
          customerName:  name,
          customerPhone: phone,
          paymentMethod: pay,
          notes:         notes,
          discount:      disc,
          subtotal:      sub,
          reverseSubtotal: revSub,
          grandTotal:    total,
          dpExcess:      (result['dp_excess'] as num?)?.toDouble() ?? 0,
          items:         snap,
          isPaid:        paid,
          isBeli:        false,
          createdAt:     createdAt,
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      uSnack(context, e.toString(), isError: true);
      setState(() => _submitting = false);
    }
  }

  // ══════════════════════════════════════════════
  //  SUBMIT BELI → langsung simpan ke database (nota
  //  BELI resmi via /finance/purchase-invoice), baru
  //  pindah ke halaman cetak.
  // ══════════════════════════════════════════════
  Future<void> _submitBeli() async {
    if (_cart.isEmpty) {
      uSnack(context, 'Keranjang masih kosong', isError: true); return;
    }
    final supplier = _nameCtrl.text.trim();
    final displayName = supplier.isNotEmpty ? supplier : 'Pembelian Umum';
    final ok = await _confirmSubmit(
      title: 'Catat Pembelian?',
      content: 'Pembelian dari "$displayName" senilai ${_rp(_total)} akan '
          'langsung tersimpan & menambah stok gudang.',
      btnLabel: 'Catat', color: _accent,
      icon: Icons.add_box_rounded,
    );
    if (!ok || !mounted) return;

    setState(() => _submitting = true);
    try {
      final snap   = List<CartItem>.from(_cart);
      final phone  = _phoneCtrl.text.trim();
      final notes  = _notesCtrl.text.trim();
      final sub    = _subtotal;
      final revSub = _revSubtotal;
      final total  = _total;
      final paid   = _isPaid;
      final disc   = _adjDpTotal + _adjOngkirPotongan + _creditApplied;
      final createdAt = _effectiveCreatedAt;

      final result = await ApiService.financeCreatePurchaseInvoice(
        header: {
          'supplier_name':  supplier,
          'supplier_phone': phone,
          'payment_method': 'CASH',
          'notes':          notes,
          'is_paid':        paid ? '1' : '0',
          'adjustments':    _buildAdjustmentsPayload(),
          'credit_applied': _creditApplied,
          'nota_date':      _notaDateStr,
        },
        items: _buildItemsPayload(),
      );

      await _clearDraft();
      if (!mounted) return;
      setState(_resetFormAfterSubmit);

      if (!context.mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => InvoicePrintPage(
          invoiceId:     result['invoice_id'],
          invoiceNo:     '${result['invoice_no'] ?? ''}',
          customerName:  displayName,
          customerPhone: phone,
          paymentMethod: paid ? 'LUNAS' : 'BELUM LUNAS',
          notes:         notes,
          discount:      disc,
          subtotal:      sub,
          reverseSubtotal: revSub,
          grandTotal:    total,
          dpExcess:      (result['dp_excess'] as num?)?.toDouble() ?? 0,
          items:         snap,
          isPaid:        paid,
          isBeli:        true,
          createdAt:     createdAt,
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      uSnack(context, e.toString(), isError: true);
      setState(() => _submitting = false);
    }
  }

  // ══════════════════════════════════════════════
  //  SUBMIT EDIT — simpan perubahan ke nota yg sudah
  //  ada (tanggal & pakai-saldo tidak bisa diubah).
  // ══════════════════════════════════════════════
  Future<void> _submitEdit() async {
    if (_cart.isEmpty) {
      uSnack(context, 'Keranjang masih kosong', isError: true); return;
    }
    if (!_isBeli && _nameCtrl.text.trim().isEmpty) {
      uSnack(context, 'Nama customer wajib diisi', isError: true); return;
    }
    final ok = await _confirmSubmit(
      title: 'Simpan Perubahan Nota?',
      content: '$_editInvoiceNo akan diperbarui. Stok & HPP lama otomatis '
          'dibalik lalu diterapkan ulang sesuai barang yang baru.',
      btnLabel: 'Simpan', color: _accent,
      icon: Icons.edit_rounded,
    );
    if (!ok || !mounted) return;

    setState(() => _submitting = true);
    try {
      final result = await ApiService.editNotaInvoice(
        txnId: widget.editTxnId!,
        header: {
          'customer_name':  _nameCtrl.text.trim(),
          'customer_phone': _phoneCtrl.text.trim(),
          'payment_method': _payMethod,
          'notes':          _notesCtrl.text.trim(),
          'is_paid':        _isPaid ? '1' : '0',
          'adjustments':    _buildAdjustmentsPayload(),
        },
        items: _buildItemsPayload(),
      );
      if (!mounted) return;
      uSnack(context, 'Nota ${result['invoice_no'] ?? ''} berhasil diperbarui');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      uSnack(context, e.toString(), isError: true);
      setState(() => _submitting = false);
    }
  }

  // ══════════════════════════════════════════════
  //  PREVIEW — ringkasan nota sebelum disimpan
  //  (murni dari state form saat ini, tanpa panggil API)
  // ══════════════════════════════════════════════
  void _showPreview() {
    if (_cart.isEmpty) {
      uSnack(context, 'Keranjang masih kosong', isError: true); return;
    }
    final party = _nameCtrl.text.trim().isEmpty
        ? (_isBeli ? 'Pembelian Umum' : '-') : _nameCtrl.text.trim();
    uShowSheet(context, (_) => USheet(
      title: 'Preview Nota',
      subtitle: 'Belum tersimpan',
      icon: Icons.visibility_rounded,
      iconColor: _accent,
      trailing: _paidBadge(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        UCard(
          padding: const EdgeInsets.symmetric(
              horizontal: USpace.base, vertical: USpace.sm),
          child: Column(children: [
            UKeyValue(_isBeli ? 'Supplier' : 'Customer', party),
            UKeyValue('Tanggal', _autoDate
                ? 'Hari ini'
                : (_manualDate != null ? _fmtDatePretty(_manualDate!) : '-')),
          ]),
        ),
        const SizedBox(height: USpace.md),
        UCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < _cart.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: UColors.divider),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: USpace.base, vertical: USpace.md),
                child: _itemLine(_cart[i], note: true),
              ),
            ],
          ]),
        ),
        const SizedBox(height: USpace.md),
        UCard(
          padding: const EdgeInsets.symmetric(
              horizontal: USpace.base, vertical: USpace.sm),
          child: Column(children: [
            UKeyValue('Subtotal', _rp(_subtotal)),
            if (_revSubtotal > 0)
              UKeyValue('Barang $_reverseLabel (arah terbalik)',
                  '- ${_rp(_revSubtotal)}', color: UColors.warning),
            for (final a in _adjustments.where((a) => a.amount > 0))
              UKeyValue(
                a.type == 'DISKON' ? 'Diskon'
                    : a.type == 'DP' ? 'DP'
                    : 'Ongkir (${a.mode == 'BEBAN' ? 'beban' : 'potongan'})',
                a.mode == 'BEBAN' && a.type == 'ONGKIR'
                    ? _rp(a.amount) : '- ${_rp(a.amount)}',
              ),
            if (_creditApplied > 0)
              UKeyValue('Pakai saldo ${_creditPartyName ?? party}',
                  '- ${_rp(_creditApplied)}', color: UColors.success),
            const Divider(height: USpace.base, color: UColors.divider),
            UKeyValue('Total', _rp(_total), bold: true, color: _accent),
          ]),
        ),
      ]),
    ));
  }

  String get _paidLabel => _isPaid
      ? (_isBeli ? 'Sudah Dibayar' : 'Lunas')
      : (_isBeli ? 'Belum Dibayar' : 'Belum Lunas');

  Widget _paidBadge() => UBadge(_paidLabel,
      color: _isPaid ? UColors.success : UColors.warning,
      icon: _isPaid ? Icons.check_circle_rounded : Icons.schedule_rounded);

  // ── Satu baris barang: nama, harga x jumlah, nominal rata kanan ──
  Widget _itemLine(CartItem c, {bool note = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(c.productName, maxLines: 2,
            overflow: TextOverflow.ellipsis, style: UText.h5)),
        const SizedBox(width: USpace.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: FittedBox(
            fit: BoxFit.scaleDown, alignment: Alignment.centerRight,
            child: UAmount((c.isReturn ? '- ' : '') + _rp(c.subtotal),
                color: c.isReturn ? UColors.warning : UColors.textDark),
          ),
        ),
      ]),
      const SizedBox(height: 2),
      Text('${_rp(c.price)}/kg × ${_fmtQty(c.qty)}', style: UText.caption),
      if (note && c.isReturn) Text('Barang $_reverseLabel (arah terbalik)',
          style: UText.caption.copyWith(
              color: UColors.warning, fontWeight: FontWeight.w700)),
      if (note && (c.note ?? '').isNotEmpty)
        Text(c.note!, style: UText.caption.copyWith(fontStyle: FontStyle.italic)),
    ],
  );

  // ── Build ──────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final editFailed = _isEditMode && _editFailed && !_editReady;
    final loading = !editFailed && (_loading || (_isEditMode && !_editReady));
    return UAppScaffold(
      title: _isEditMode ? 'Edit Nota' : 'Buat Nota',
      subtitle: _isEditMode
          ? (_editInvoiceNo.isEmpty ? null : _editInvoiceNo)
          : (_isBeli ? 'Pembelian barang' : 'Penjualan barang'),
      actions: [
        if (!_isEditMode) ...[
          UHeaderIconBtn(icon: Icons.folder_shared_rounded,
              tooltip: 'Draft Bersama', onTap: _openSharedDrafts),
          UHeaderIconBtn(icon: Icons.history_rounded,
              tooltip: 'Riwayat Nota',
              onTap: () => Navigator.push(context,
                  uRoute(const NotaHistoryPage()))),
        ],
      ],
      bottomBar: loading || editFailed ? null : _buildSubmitBar(),
      body: loading
          ? const USkeletonList(count: 4, hero: true)
          : editFailed
              ? UErrorState(
                  title: 'Gagal memuat nota',
                  onRetry: () {
                    setState(() => _editFailed = false);
                    _loadEditData();
                  })
              : ListView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                      USpace.base, USpace.base, USpace.base, USpace.x2l),
                  children: [
                    _buildHero(),
                    const SizedBox(height: USpace.base),
                    _buildPartyCard(),
                    const SizedBox(height: USpace.base),
                    _buildAddItemCard(),
                    const SizedBox(height: USpace.lg),
                    ..._buildCart(),
                    const SizedBox(height: USpace.base),
                    _buildAdjustmentsCard(),
                    const SizedBox(height: USpace.base),
                    _buildSummaryCard(),
                  ],
                ),
    );
  }

  // ── Hero: total berjalan + pilihan Jual / Beli ──
  Widget _buildHero() => GestureDetector(
    onHorizontalDragEnd: (d) {
      final v = d.primaryVelocity ?? 0;
      if (v > 200) _switchMode(true);   // geser kanan → BELI
      if (v < -200) _switchMode(false);  // geser kiri  → JUAL
    },
    child: UGlassHero(
      accent: _isBeli ? UColors.aqua : UColors.cyan,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        UHeroAmount(
          label: _isBeli ? 'Total Nota Pembelian' : 'Total Nota Penjualan',
          value: _rp(_total),
          caption: _cart.isEmpty
              ? 'Belum ada barang di nota ini'
              : '${_cart.length} jenis barang · $_paidLabel',
          trailing: UHeaderIconBtn(icon: Icons.tune_rounded,
              tooltip: 'Pengaturan Nota', onTap: _openNotaSettings),
        ),
        if (!_isEditMode) ...[
          const SizedBox(height: USpace.base),
          USegmented(
            onGlass: true,
            labels: const ['Jual', 'Beli'],
            icons: const [Icons.sell_rounded, Icons.add_shopping_cart_rounded],
            index: _isBeli ? 1 : 0,
            onChanged: (i) => _switchMode(i == 1),
          ),
          const SizedBox(height: USpace.sm),
          Text(_isBeli
              ? 'Geser kiri untuk Nota Jual'
              : 'Geser kanan untuk Nota Beli',
              textAlign: TextAlign.center, style: UText.heroCaption),
        ],
      ]),
    ),
  );

  // ── Info customer / supplier, pembayaran, tanggal ──
  Widget _buildPartyCard() => USectionCard(
    title: _isBeli ? 'Info Supplier' : 'Info Customer',
    icon: _isBeli ? Icons.store_rounded : Icons.person_rounded,
    iconColor: _accent,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_loadingBalances)
        const Padding(
          padding: EdgeInsets.only(bottom: USpace.md),
          child: USkeleton(height: 36, radius: URadius.full),
        )
      else if (_partyBalances.isNotEmpty) ...[
        UFieldLabel(_isBeli
            ? 'Saldo kita di pemasok, ketuk untuk memilih'
            : 'Saldo orang di kita, ketuk untuk memilih'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(children: [
            for (var i = 0; i < _partyBalances.length; i++) ...[
              if (i > 0) const SizedBox(width: USpace.sm),
              _balanceChip(_partyBalances[i]),
            ],
          ]),
        ),
        const SizedBox(height: USpace.md),
      ],
      UField(
        controller: _nameCtrl,
        focusNode: _nameFocus,
        label: _isBeli ? 'Nama Supplier (opsional)' : 'Nama Customer *',
        hint: _isBeli ? 'Pak Budi / Agen' : 'Budi Santoso',
        prefixIcon: _isBeli ? Icons.store_rounded : Icons.person_rounded,
      ),
      const SizedBox(height: USpace.sm),
      Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
        UTonalButton(label: 'Dari Kontak', icon: Icons.contacts_rounded,
            color: _accent, onTap: _pickContact),
        UTonalButton(label: 'Riwayat Nama', icon: Icons.history_rounded,
            color: _accent, onTap: _pickFromPartyHistory),
      ]),
      const SizedBox(height: USpace.md),
      UField(
        controller: _phoneCtrl,
        label: _isBeli ? 'No. HP Supplier (opsional)' : 'No. HP (opsional)',
        hint: '08xxxxxxxxxx',
        prefixIcon: Icons.phone_rounded,
        keyboard: TextInputType.phone,
      ),
      const SizedBox(height: USpace.md),

      // Status lunas / hutang
      UFieldLabel(_isBeli ? 'Status Bayar ke Supplier' : 'Status Pembayaran'),
      USegmented(
        labels: _isBeli
            ? const ['Sudah Dibayar', 'Belum Dibayar']
            : const ['Lunas', 'Belum Lunas'],
        icons: const [Icons.check_circle_rounded, Icons.schedule_rounded],
        index: _isPaid ? 0 : 1,
        color: _isPaid ? UColors.success : UColors.warning,
        onChanged: (i) => setState(() => _isPaid = i == 0),
      ),

      // Saldo hutang/piutang pihak, bisa dipakai sebagai DP. Disembunyikan
      // saat edit -- kredit tidak bisa diubah lewat edit.
      if (!_isEditMode && _creditChecking)
        const Padding(
          padding: EdgeInsets.only(top: USpace.md),
          child: Row(children: [
            SizedBox(width: 14, height: 14,
                child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: USpace.sm),
            Text('Mengecek saldo', style: UText.caption),
          ]),
        )
      else if (!_isEditMode && _creditAvailable > 0)
        Padding(
          padding: const EdgeInsets.only(top: USpace.md),
          child: _buildCreditBox(),
        ),

      // Tanggal nota (tidak bisa diubah lewat edit)
      if (!_isEditMode) ...[
        const SizedBox(height: USpace.md),
        UPickerField(
          label: 'Tanggal Nota',
          value: _autoDate || _manualDate == null
              ? null : _fmtDatePretty(_manualDate!),
          hint: 'Otomatis (hari ini)',
          icon: Icons.event_rounded,
          onTap: _pickNotaDate,
          onClear: () => setState(() { _autoDate = true; _manualDate = null; }),
        ),
      ],

      // Metode pembayaran, hanya untuk JUAL
      if (!_isBeli) ...[
        const SizedBox(height: USpace.md),
        const UFieldLabel('Metode Pembayaran'),
        USegmented(
          labels: const ['Tunai', 'Transfer', 'QRIS'],
          icons: const [Icons.payments_rounded, Icons.account_balance_rounded,
              Icons.qr_code_scanner_rounded],
          index: _payMethods.indexOf(_payMethod),
          onChanged: (i) => setState(() => _payMethod = _payMethods[i]),
        ),
      ],
    ]),
  );

  static const _payMethods = ['CASH', 'TRANSFER', 'QRIS'];

  Future<void> _pickNotaDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _manualDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() { _autoDate = false; _manualDate = picked; });
    }
  }

  Widget _balanceChip(Map<String, dynamic> p) {
    final name = '${p['party_name'] ?? ''}';
    final remaining = (p['remaining'] as num?)?.toDouble() ?? 0;
    return UChoiceChip(
      label: '$name · ${_rp(remaining)}',
      selected: _nameCtrl.text.trim().toLowerCase() == name.trim().toLowerCase(),
      color: _accent,
      onTap: () => _pickPartyBalance(name),
    );
  }

  Widget _buildCreditBox() => Container(
    padding: const EdgeInsets.all(USpace.md),
    decoration: BoxDecoration(
      color: UColors.success.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(URadius.md),
      border: Border.all(color: UColors.success.withValues(alpha: 0.30)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.savings_rounded, color: UColors.success, size: 20),
        const SizedBox(width: USpace.sm),
        Expanded(child: Text(
            _isBeli
                ? 'Saldo kita di ${_creditPartyName ?? ''}: ${_rp(_creditAvailable)}'
                : 'Saldo ${_creditPartyName ?? ''} di kita: ${_rp(_creditAvailable)}',
            style: UText.bodyS.copyWith(
                color: UColors.success, fontWeight: FontWeight.w700))),
      ]),
      const SizedBox(height: USpace.sm),
      UField(
        controller: _creditCtrl,
        label: 'Saldo yang dipakai',
        hint: '0',
        prefixText: 'Rp ',
        keyboard: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: USpace.sm),
      UTonalButton(
        label: 'Pakai Semua',
        icon: Icons.done_all_rounded,
        color: UColors.success,
        onTap: () => setState(() => _creditCtrl.text =
            _creditAvailable.clamp(0, _rawTotal).toStringAsFixed(0)),
      ),
    ]),
  );

  // ── Form tambah barang ──
  Widget _buildAddItemCard() {
    final mat = _selMat;
    return USectionCard(
      title: _isBeli ? 'Barang yang Dibeli' : 'Tambah Barang',
      icon: Icons.add_shopping_cart_rounded,
      iconColor: _accent,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UPickerField(
          label: 'Nama Barang',
          value: mat == null
              ? null : '${mat['name'] ?? mat['material_name'] ?? '-'}',
          hint: 'Cari & pilih barang',
          icon: Icons.search_rounded,
          onTap: _showMaterialPicker,
        ),
        const SizedBox(height: USpace.sm),
        UTonalButton(label: 'Tambah barang baru', icon: Icons.add_rounded,
            color: _accent, onTap: _addNewMaterial),
        if (mat != null) ...[
          const SizedBox(height: USpace.md),
          _buildStockInfo(mat),
        ],

        // Arah kebalik: hanya relevan kalau sudah ada barang lain di nota
        // ini (baris pertama selalu arah normal).
        if (_cart.isNotEmpty) ...[
          const SizedBox(height: USpace.md),
          USwitchRow(
            icon: Icons.swap_horiz_rounded,
            label: 'Barang arah terbalik',
            caption: _isBeli
                ? 'Barang ini kita JUAL balik ke pemasok'
                : 'Barang ini kita BELI balik dari customer',
            value: _addAsReturn,
            onChanged: (v) => setState(() => _addAsReturn = v),
          ),
        ],
        const SizedBox(height: USpace.md),

        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(flex: 3, child: UField(
            controller: _priceCtrl,
            label: _isBeli
                ? (_addAsReturn ? 'Harga Jual / kg *' : 'Harga Beli / kg *')
                : (_addAsReturn ? 'Harga Beli / kg *' : 'Harga Jual / kg *'),
            hint: '150000',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
          )),
          const SizedBox(width: USpace.md),
          Expanded(flex: 2, child: UField(
            controller: _qtyCtrl,
            label: 'Jumlah (kg)',
            hint: '0',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          )),
        ]),
        if (_showStockWarning) ...[
          const SizedBox(height: USpace.md),
          UInfoBox(
            'Jumlah melebihi stok tersedia (${financeQty(_selStock)} kg).',
            variant: UInfoBoxVariant.warning,
          ),
          const SizedBox(height: USpace.sm),
          UTonalButton(label: 'Tambah Stok', icon: Icons.add_rounded,
              color: UColors.warning, onTap: _addStockForSelected),
        ],
        const SizedBox(height: USpace.md),
        UField(
          controller: _itemNoteCtrl,
          label: 'Catatan barang (opsional)',
          hint: 'Contoh: barang kotor, sisa lot kemarin',
          prefixIcon: Icons.notes_rounded,
        ),
        if (_previewQty > 0 && _manualPrice > 0) ...[
          const SizedBox(height: USpace.sm),
          UKeyValue('Nilai barang ini', _rp(_previewSub),
              bold: true, color: _accent),
        ],
        const SizedBox(height: USpace.md),
        USecondaryButton(
          label: 'Tambah ke Keranjang',
          icon: Icons.add_shopping_cart_rounded,
          color: _accent,
          onPressed: _addToCart,
        ),
      ]),
    );
  }

  Widget _buildStockInfo(Map<String, dynamic> mat) {
    final stok = double.tryParse('${mat['qty_kg'] ?? mat['stock'] ?? 0}') ?? 0.0;
    final hpp = double.tryParse('${mat['avg_cost_per_kg'] ?? 0}') ?? 0.0;
    final unit = '${mat['unit'] ?? 'kg'}';
    return UStatRow(children: [
      UMiniStat(
        value: '${financeQty(stok)} $unit',
        label: _isBeli ? 'Stok (akan bertambah)' : 'Stok tersedia',
        color: _isBeli ? _accent : (stok > 0 ? UColors.success : UColors.danger),
      ),
      if (hpp > 0)
        UMiniStat(value: '${_rp(hpp)} / $unit', label: 'HPP rata-rata'),
    ]);
  }

  // ── Keranjang ──
  List<Widget> _buildCart() => [
    USectionHeader(
      title: _isBeli ? 'Daftar Barang Beli' : 'Keranjang',
      trailing: _cart.isEmpty ? null : UTonalButton(
        label: 'Hapus Semua',
        icon: Icons.delete_rounded,
        color: UColors.danger,
        onTap: () {
          setState(() => _cart.clear());
          _saveDraft();
        },
      ),
    ),
    const SizedBox(height: USpace.md),
    if (_cart.isEmpty)
      UCard(
        child: UEmptyState(
          compact: true,
          icon: _isBeli
              ? Icons.shopping_basket_rounded : Icons.shopping_cart_rounded,
          color: _accent,
          title: _isBeli ? 'Belum ada barang beli' : 'Belum ada barang',
          subtitle: 'Pilih barang di atas lalu tekan "Tambah ke Keranjang".',
        ),
      )
    else
      UCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (var i = 0; i < _cart.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: UColors.divider),
            _buildCartRow(i),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: USpace.base, vertical: USpace.sm),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(URadius.lg)),
            ),
            child: Column(children: [
              UKeyValue('${_isBeli ? 'Total Beli' : 'Subtotal'} '
                  '(${_cart.length} item)', _rp(_subtotal), bold: true),
              if (_revSubtotal > 0)
                UKeyValue('Barang $_reverseLabel (arah terbalik)',
                    '- ${_rp(_revSubtotal)}', color: UColors.warning),
            ]),
          ),
        ]),
      ),
  ];

  Widget _buildCartRow(int i) {
    final item = _cart[i];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          USpace.base, USpace.md, USpace.base, USpace.sm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 28, height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Text('${i + 1}', style: UText.caption.copyWith(
              color: _accent, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: USpace.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _itemLine(item),
          Row(children: [
            Expanded(child: Wrap(
              spacing: USpace.sm, runSpacing: USpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (item.isReturn)
                  UBadge(_reverseLabel, color: UColors.warning,
                      icon: Icons.swap_horiz_rounded),
                if ((item.note ?? '').isNotEmpty)
                  Text(item.note!, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: UText.caption.copyWith(fontStyle: FontStyle.italic)),
              ],
            )),
            UIconAction(Icons.edit_rounded, size: 34, color: _accent,
                tooltip: 'Ubah barang', onTap: () => _editItem(i)),
            const SizedBox(width: USpace.sm),
            UIconAction(Icons.delete_rounded, size: 34, color: UColors.danger,
                tooltip: 'Hapus barang', onTap: () {
              setState(() => _cart.removeAt(i));
              _saveDraft();
            }),
          ]),
        ])),
      ]),
    );
  }

  // ── Potongan & biaya (Diskon / DP / Ongkir) ──
  Widget _buildAdjustmentsCard() => USectionCard(
    title: 'Potongan & Biaya',
    icon: Icons.calculate_rounded,
    iconColor: _accent,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_adjustments.isEmpty)
        Text(_isBeli
            ? 'Belum ada DP atau ongkir di nota ini.'
            : 'Belum ada diskon, DP, atau ongkir di nota ini.',
            style: UText.bodyS),
      for (var i = 0; i < _adjustments.length; i++) ...[
        if (i > 0) const SizedBox(height: USpace.md),
        _buildAdjRow(i),
      ],
      const SizedBox(height: USpace.md),
      UTonalButton(label: 'Tambah Potongan/Biaya', icon: Icons.add_rounded,
          color: _accent,
          onTap: () => setState(() => _adjustments.add(_AdjRow()))),
    ]),
  );

  Widget _buildAdjRow(int i) {
    final row = _adjustments[i];
    return Container(
      key: ObjectKey(row),
      padding: const EdgeInsets.all(USpace.md),
      decoration: BoxDecoration(
        color: UColors.surface,
        borderRadius: BorderRadius.circular(URadius.md),
        border: Border.all(color: UColors.divider),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: UDropdownField<String>(
            label: 'Jenis',
            value: row.type,
            items: [
              // Diskon hanya untuk Jual -- lihat _switchMode() yg membuang
              // baris DISKON saat ganti ke Beli.
              if (!_isBeli) ('DISKON', 'Diskon'),
              ('DP', 'DP'),
              ('ONGKIR', 'Ongkir'),
            ],
            onChanged: (v) => setState(() => row.type = v ?? 'DP'),
          )),
          const SizedBox(width: USpace.sm),
          Padding(
            padding: const EdgeInsets.only(bottom: USpace.xs + 2),
            child: UIconAction(Icons.delete_rounded, color: UColors.danger,
                tooltip: 'Hapus baris', onTap: () => setState(() {
              _adjustments[i].dispose();
              _adjustments.removeAt(i);
            })),
          ),
        ]),
        const SizedBox(height: USpace.md),
        UField(
          controller: row.amountCtrl,
          label: 'Jumlah',
          hint: '0',
          prefixText: 'Rp ',
          keyboard: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
        ),
        if (row.type == 'ONGKIR') ...[
          const SizedBox(height: USpace.md),
          const UFieldLabel('Ongkir dicatat sebagai'),
          USegmented(
            labels: const ['Beban', 'Potongan'],
            index: row.mode == 'BEBAN' ? 0 : 1,
            color: _accent,
            onChanged: (m) => setState(
                () => row.mode = m == 0 ? 'BEBAN' : 'POTONGAN'),
          ),
          const SizedBox(height: USpace.xs + 2),
          Text(row.mode == 'BEBAN'
              ? 'Masuk ke pengeluaran, tidak memotong total nota.'
              : 'Langsung memotong total nota.', style: UText.caption),
          if (row.mode == 'BEBAN') ...[
            const SizedBox(height: USpace.md),
            UField(
              controller: row.categoryCtrl,
              label: 'Kategori (opsional)',
              hint: 'BBM / Transportasi',
              prefixIcon: Icons.category_rounded,
            ),
          ],
        ],
      ]),
    );
  }

  // ── Catatan + rincian total + preview & draft ──
  Widget _buildSummaryCard() => USectionCard(
    title: _isBeli ? 'Ringkasan Pembelian' : 'Ringkasan Pembayaran',
    icon: Icons.receipt_long_rounded,
    iconColor: _accent,
    trailing: _paidBadge(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      UField(
        controller: _notesCtrl,
        label: _isBeli ? 'Catatan Pembelian (opsional)' : 'Catatan (opsional)',
        hint: _isBeli
            ? 'Contoh: kualitas bagus, barang dari Pak Budi'
            : 'Terima kasih sudah belanja!',
        prefixIcon: Icons.notes_rounded,
        maxLines: 2,
      ),
      const SizedBox(height: USpace.md),
      UKeyValue('Subtotal (${_cart.length} item)', _rp(_subtotal)),
      if (_revSubtotal > 0)
        UKeyValue('Barang $_reverseLabel (arah terbalik)',
            '- ${_rp(_revSubtotal)}', color: UColors.warning),
      if (_adjDiskonTotal > 0)
        UKeyValue('Diskon', '- ${_rp(_adjDiskonTotal)}', color: UColors.danger),
      if (_adjDpTotal > 0)
        UKeyValue('DP', '- ${_rp(_adjDpTotal)}', color: UColors.danger),
      if (_adjOngkirPotongan > 0)
        UKeyValue('Ongkir (potongan)', '- ${_rp(_adjOngkirPotongan)}',
            color: UColors.danger),
      if (_creditApplied > 0)
        UKeyValue('Pakai Saldo', '- ${_rp(_creditApplied)}',
            color: UColors.success),
      const Divider(height: USpace.base, color: UColors.divider),
      UKeyValue(_isBeli ? 'Total Modal Beli' : 'Total', _rp(_total),
          bold: true, color: _accent),
      if (_adjOngkirBeban > 0)
        Text('Ongkir ${_rp(_adjOngkirBeban)} dicatat terpisah sebagai pengeluaran.',
            style: UText.caption),
      const SizedBox(height: USpace.md),
      Row(children: [
        Expanded(child: USecondaryButton(label: 'Preview', height: 46,
            icon: Icons.visibility_rounded, color: _accent,
            onPressed: _showPreview)),
        if (!_isEditMode) ...[
          const SizedBox(width: USpace.sm + 2),
          Expanded(child: USecondaryButton(label: 'Simpan Draft', height: 46,
              icon: Icons.save_rounded, color: _accent,
              onPressed: _saveSharedDraft)),
        ],
      ]),
    ]),
  );

  // ── Bar bawah: total + tombol simpan, selalu terlihat ──
  Widget _buildSubmitBar() => UBottomBar(
    child: Row(children: [
      Expanded(
        flex: 2,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Total', style: UText.caption),
            FittedBox(
              fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: UAmount(_rp(_total), size: 18, color: _accent),
            ),
          ],
        ),
      ),
      const SizedBox(width: USpace.md),
      Expanded(
        flex: 3,
        child: UPrimaryButton(
          label: _isEditMode
              ? 'Simpan Nota'
              : (_isBeli ? 'Catat Pembelian' : 'Buat & Cetak'),
          icon: _isEditMode
              ? Icons.save_rounded
              : (_isBeli ? Icons.add_shopping_cart_rounded : Icons.print_rounded),
          color: _accent,
          loading: _submitting,
          onPressed: _submitting
              ? null
              : (_isEditMode
                  ? _submitEdit
                  : (_isBeli ? _submitBeli : _submitJual)),
        ),
      ),
    ]),
  );
}

// ════════════════════════════════════════════
//  PILIH BARANG GUDANG (cari + kategori + stok & HPP)
// ════════════════════════════════════════════
class _MaterialPickerSheet extends StatefulWidget {
  final List<dynamic> materials;
  final bool isBeli;
  final int? selectedId;
  const _MaterialPickerSheet({
    required this.materials, required this.isBeli, this.selectedId});
  @override
  State<_MaterialPickerSheet> createState() => _MaterialPickerSheetState();
}

class _MaterialPickerSheetState extends State<_MaterialPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _cat = '';

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  String _catOf(dynamic m) => '${m['category'] ?? ''}'.trim();

  @override
  Widget build(BuildContext context) {
    final cats = {
      for (final m in widget.materials) if (_catOf(m).isNotEmpty) _catOf(m),
    }.toList()..sort();
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = widget.materials.where((m) {
      final name = '${m['name'] ?? m['material_name'] ?? ''}'.toLowerCase();
      return (q.isEmpty || name.contains(q)) &&
          (_cat.isEmpty || _catOf(m) == _cat);
    }).toList();

    return USheet(
      title: 'Pilih Barang Gudang',
      subtitle: '${widget.materials.length} jenis barang',
      icon: Icons.inventory_2_rounded,
      iconColor: UColors.teal,
      heightFactor: 0.82,
      scrollable: false,
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: USpace.lg),
          child: USearchField(
            controller: _searchCtrl,
            hint: 'Cari nama barang',
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (cats.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(USpace.lg, USpace.md, USpace.lg, 0),
            child: Row(children: [
              UChoiceChip(label: 'Semua', selected: _cat.isEmpty,
                  color: UColors.teal, onTap: () => setState(() => _cat = '')),
              for (final c in cats) ...[
                const SizedBox(width: USpace.sm),
                UChoiceChip(label: c, selected: _cat == c, color: UColors.teal,
                    onTap: () => setState(() => _cat = _cat == c ? '' : c)),
              ],
            ]),
          ),
        const SizedBox(height: USpace.sm),
        Expanded(
          child: filtered.isEmpty
              ? UEmptyState(
                  compact: true,
                  icon: Icons.search_off_rounded,
                  title: widget.materials.isEmpty
                      ? 'Belum ada barang di gudang'
                      : 'Barang tidak ditemukan',
                  subtitle: widget.materials.isEmpty
                      ? 'Tutup lalu pilih "Tambah barang baru".'
                      : 'Coba kata kunci atau kategori lain.',
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                      USpace.lg, USpace.xs, USpace.lg, USpace.lg),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: USpace.sm),
                  itemBuilder: (_, i) => _row(filtered[i]),
                ),
        ),
      ]),
    );
  }

  Widget _row(dynamic m) {
    final id = int.tryParse('${m['id']}') ?? 0;
    final stok = double.tryParse('${m['qty_kg'] ?? m['stock'] ?? 0}') ?? 0.0;
    final hpp = double.tryParse('${m['avg_cost_per_kg'] ?? 0}') ?? 0.0;
    final unit = '${m['unit'] ?? 'kg'}';
    final stokColor = widget.isBeli
        ? UColors.textMid
        : (stok > 0 ? UColors.success : UColors.danger);
    return UListItem(
      icon: id == widget.selectedId
          ? Icons.check_rounded : Icons.inventory_2_rounded,
      iconColor: id == widget.selectedId ? UColors.primary : UColors.teal,
      title: '${m['name'] ?? m['material_name'] ?? '-'}',
      titleMaxLines: 2,
      subtitle: hpp > 0 ? 'HPP ${_rp(hpp)} / $unit' : null,
      amount: '${financeQty(stok)} $unit',
      amountColor: stokColor,
      amountNote: !widget.isBeli && stok <= 0 ? 'stok habis' : 'stok',
      onTap: () => Navigator.pop(context, id),
    );
  }
}

// ════════════════════════════════════════════
//  DRAFT BERSAMA (tersimpan di server, semua admin)
//  Mengembalikan form_data draft yang dipilih.
// ════════════════════════════════════════════
class _SharedDraftsSheet extends StatefulWidget {
  const _SharedDraftsSheet();
  @override
  State<_SharedDraftsSheet> createState() => _SharedDraftsSheetState();
}

class _SharedDraftsSheetState extends State<_SharedDraftsSheet> {
  List<dynamic> _drafts = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final list = await ApiService.financeListNotaDrafts();
      if (!mounted) return;
      setState(() { _drafts = List<dynamic>.from(list); _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _err = uErrorText(e); _loading = false; });
    }
  }

  Future<void> _delete(Map<String, dynamic> d, dynamic raw) async {
    final ok = await uConfirm(context,
        title: 'Hapus draft ini?',
        message: 'Draft "${d['draft_name'] ?? '-'}" akan hilang untuk semua admin.',
        confirmLabel: 'Hapus', color: UColors.danger, icon: Icons.delete_rounded);
    if (!ok) return;
    try {
      await ApiService.financeDeleteNotaDraft(int.tryParse('${d['id']}') ?? 0);
      if (mounted) setState(() => _drafts.remove(raw));
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) => USheet(
    title: 'Draft Bersama',
    subtitle: 'Bisa dilanjutkan oleh semua admin',
    icon: Icons.folder_shared_rounded,
    heightFactor: 0.65,
    scrollable: false,
    padding: EdgeInsets.zero,
    child: _loading
        ? const USkeletonList(count: 4,
            padding: EdgeInsets.symmetric(horizontal: USpace.lg))
        : _err != null
            ? UErrorState(onRetry: _load,
                title: 'Gagal memuat draft', subtitle: _err!)
            : _drafts.isEmpty
                ? const UEmptyState(
                    compact: true,
                    icon: Icons.folder_open_rounded,
                    title: 'Belum ada draft bersama',
                    subtitle: 'Isi nota lalu tekan "Simpan Draft" untuk '
                        'melanjutkannya nanti atau dari akun admin lain.')
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                        USpace.lg, USpace.xs, USpace.lg, USpace.lg),
                    itemCount: _drafts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: USpace.sm),
                    itemBuilder: (_, i) => _row(_drafts[i]),
                  ),
  );

  Widget _row(dynamic raw) {
    final d = Map<String, dynamic>.from(raw);
    final isBeli = '${d['nota_type']}' == 'BELI';
    final accent = isBeli ? UColors.teal : UColors.primary;
    return UListItem(
      icon: isBeli ? Icons.shopping_basket_rounded : Icons.sell_rounded,
      iconColor: accent,
      title: '${d['draft_name'] ?? '-'}',
      subtitle: 'oleh ${d['created_by_name'] ?? '-'} · '
          '${uDateTimeLabel('${d['updated_at_wib'] ?? ''}')}',
      below: UBadge(isBeli ? 'Nota Beli' : 'Nota Jual', color: accent),
      trailing: UIconAction(Icons.delete_rounded, color: UColors.danger,
          tooltip: 'Hapus draft', onTap: () => _delete(d, raw)),
      onTap: () => Navigator.pop(
          context, Map<String, dynamic>.from(d['form_data'] ?? {})),
    );
  }
}

// ════════════════════════════════════════════
//  PENGATURAN NOTA — Bottom Sheet
// ════════════════════════════════════════════
class _NotaSettingsSheet extends StatefulWidget {
  const _NotaSettingsSheet();
  @override
  State<_NotaSettingsSheet> createState() => _NotaSettingsSheetState();
}

class _NotaSettingsSheetState extends State<_NotaSettingsSheet> {
  final _nameCtrl  = TextEditingController();
  final _addrCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  Uint8List? _logoBytes;   // logo tersimpan (dari server) atau baru dipilih
  String?    _logoMime;
  bool       _loadingProfile = true;
  bool       _saving  = false;

  @override
  void initState() { super.initState(); _loadCurrentSettings(); }

  @override
  void dispose() {
    _nameCtrl.dispose(); _addrCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  // Profil umum (bukan per akun) — sumber tunggal dipakai bareng web.
  Future<void> _loadCurrentSettings() async {
    try {
      final p = await ApiService.getCompanyProfile();
      if (!mounted) return;
      setState(() {
        _nameCtrl.text  = (p['company_name'] ?? '').toString();
        _addrCtrl.text  = (p['address'] ?? '').toString();
        _phoneCtrl.text = (p['phone'] ?? '').toString();
        final uri = (p['logo_data_uri'] ?? '').toString();
        if (uri.startsWith('data:') && uri.contains('base64,')) {
          try { _logoBytes = base64Decode(uri.split('base64,').last); } catch (_) {}
        }
        _loadingProfile = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loadingProfile = false);
        uSnack(context, 'Gagal memuat profil: ${uErrorText(e)}', isError: true);
      }
    }
  }

  Future<void> _pickLogo() async {
    try {
      final xfile = await ImagePicker().pickImage(
          source: ImageSource.gallery, imageQuality: 80, maxWidth: 400);
      if (xfile == null || !mounted) return;
      final bytes = await xfile.readAsBytes();
      setState(() {
        _logoBytes = bytes;
        _logoMime  = xfile.mimeType ?? 'image/png';
      });
    } catch (e) {
      if (mounted) uSnack(context, 'Gagal memilih gambar: ${uErrorText(e)}', isError: true);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiService.updateCompanyProfile(
        name:      _nameCtrl.text.trim(),
        address:   _addrCtrl.text.trim(),
        phone:     _phoneCtrl.text.trim(),
        logoBytes: _logoBytes,
        logoMime:  _logoMime,
      );
      if (mounted) {
        Navigator.pop(context);
        uSnack(context, 'Pengaturan nota disimpan, berlaku untuk semua akun');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        uSnack(context, 'Gagal menyimpan: ${uErrorText(e)}', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return USheet(
      title: 'Pengaturan Nota',
      subtitle: 'Berlaku untuk semua akun dan perangkat',
      icon: Icons.tune_rounded,
      footer: UPrimaryButton(
        label: 'Simpan Pengaturan',
        icon: Icons.save_rounded,
        loading: _saving,
        onPressed: _saving ? null : _save,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const UFieldLabel('Logo Perusahaan'),
        Row(children: [
          Container(
            width: 72, height: 72,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: UColors.card,
              borderRadius: BorderRadius.circular(URadius.md),
              border: Border.all(color: UColors.inputBorder),
            ),
            child: _loadingProfile
                ? const USkeleton(height: 72, radius: 0)
                : _logoBytes != null
                    ? Image.memory(_logoBytes!, fit: BoxFit.contain)
                    : const Icon(Icons.image_rounded,
                        color: UColors.textLight, size: 30),
          ),
          const SizedBox(width: USpace.md),
          Expanded(child: Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
            UTonalButton(label: 'Pilih dari Galeri',
                icon: Icons.photo_library_rounded, onTap: _pickLogo),
            if (_logoBytes != null)
              UTonalButton(label: 'Hapus Logo', icon: Icons.delete_rounded,
                  color: UColors.danger,
                  onTap: () => setState(() => _logoBytes = null)),
          ])),
        ]),
        const SizedBox(height: USpace.base),
        UField(
          controller: _nameCtrl,
          label: 'Nama Perusahaan / Toko',
          hint: 'Contoh: Toko Maju Jaya',
          prefixIcon: Icons.store_rounded,
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: _addrCtrl,
          label: 'Alamat',
          hint: 'Jl. Contoh No. 1, Kota',
          prefixIcon: Icons.location_on_rounded,
          maxLines: 2,
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: _phoneCtrl,
          label: 'No. Telepon / WhatsApp',
          hint: '08xxxxxxxxxx',
          prefixIcon: Icons.phone_rounded,
          keyboard: TextInputType.phone,
        ),
      ]),
    );
  }
}
