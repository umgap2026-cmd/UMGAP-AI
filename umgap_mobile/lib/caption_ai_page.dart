import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'u_kit.dart';

// ════════════════════════════════════════════
//  CAPTION AI — generate caption produk (OpenAI),
//  mirror /caption di web (templates/caption.html
//  bagian "Caption AI").
// ════════════════════════════════════════════
class CaptionAiPage extends StatefulWidget {
  const CaptionAiPage({super.key});
  @override
  State<CaptionAiPage> createState() => _CaptionAiPageState();
}

class _CaptionAiPageState extends State<CaptionAiPage> {
  final _productCtrl = TextEditingController();
  final _priceCtrl   = TextEditingController();
  final _brandCtrl   = TextEditingController();
  final _notesCtrl   = TextEditingController();

  String _platform = 'Instagram';
  String _style    = 'Santai';
  bool   _loading  = false;
  List<String> _variants = [];

  static const _platforms = ['Instagram', 'TikTok', 'WhatsApp'];
  static const _styles    = ['Santai', 'Promo', 'Storytelling', 'Serius'];

  @override
  void dispose() {
    _productCtrl.dispose(); _priceCtrl.dispose();
    _brandCtrl.dispose(); _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_productCtrl.text.trim().isEmpty) {
      uSnack(context, 'Nama produk wajib diisi', isError: true);
      return;
    }
    setState(() { _loading = true; _variants = []; });
    try {
      final caption = await ApiService.generateCaptionAi(
        product: _productCtrl.text.trim(),
        price: _priceCtrl.text.trim(),
        brand: _brandCtrl.text.trim(),
        platform: _platform,
        style: _style,
        notes: _notesCtrl.text.trim(),
      );
      final parts = caption
          .split(RegExp(r'─+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (!mounted) return;
      setState(() => _variants = parts.isEmpty ? [caption.trim()] : parts);
    } catch (e) {
      if (!mounted) return;
      uSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    uSnack(context, 'Caption disalin');
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Caption AI',
      subtitle: 'Buat teks promosi produk',
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        children: [
          USectionCard(
            title: 'Info Produk',
            icon: Icons.inventory_2_rounded,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              UField(controller: _productCtrl, label: 'Nama Produk *',
                  hint: 'Contoh: Kabel Tembaga BC 2.5mm', prefixIcon: Icons.label_rounded),
              const SizedBox(height: USpace.md),
              UField(controller: _priceCtrl, label: 'Harga (opsional)',
                  hint: 'Contoh: 150000', prefixIcon: Icons.payments_rounded,
                  keyboard: TextInputType.number),
              const SizedBox(height: USpace.md),
              UField(controller: _brandCtrl, label: 'Brand / Toko (opsional)',
                  hint: 'Contoh: ARV LOGAM', prefixIcon: Icons.storefront_rounded),
              const SizedBox(height: USpace.md),
              UField(controller: _notesCtrl, label: 'Catatan Pendukung (opsional)',
                  hint: 'Contoh: stok terbatas, promo akhir bulan', maxLines: 2),
            ]),
          ),
          const SizedBox(height: USpace.md),
          USectionCard(
            title: 'Gaya Caption',
            icon: Icons.tune_rounded,
            iconColor: UColors.purple,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const UFieldLabel('Platform'),
              Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
                for (final p in _platforms)
                  UChoiceChip(label: p, selected: _platform == p,
                      onTap: () => setState(() => _platform = p)),
              ]),
              const SizedBox(height: USpace.base),
              const UFieldLabel('Gaya Penulisan'),
              Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
                for (final s in _styles)
                  UChoiceChip(label: s, selected: _style == s,
                      onTap: () => setState(() => _style = s)),
              ]),
            ]),
          ),
          const SizedBox(height: USpace.base),
          UPrimaryButton(
            label: 'Buat Caption',
            icon: Icons.auto_awesome_rounded,
            loading: _loading,
            onPressed: _loading ? null : _generate,
          ),
          if (_variants.isNotEmpty) ...[
            const SizedBox(height: USpace.xl),
            USectionHeader(title: 'Hasil', subtitle: '${_variants.length} versi caption'),
            const SizedBox(height: USpace.md),
            for (final (i, text) in _variants.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: USpace.md),
                child: UCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      UBadge('Versi ${i + 1}', color: UColors.primary),
                      const Spacer(),
                      UTonalButton(label: 'Salin', icon: Icons.copy_rounded,
                          onTap: () => _copy(text)),
                    ]),
                    const SizedBox(height: USpace.md),
                    SelectableText(text,
                        style: UText.body.copyWith(color: UColors.textDark)),
                  ]),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
