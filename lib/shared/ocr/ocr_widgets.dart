import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/constants/kbli_constants.dart';
import 'package:ipardasbor/shared/ocr/ocr_models.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';

/// Dua ikon kecil untuk suffixIcon TextField: tempel dari clipboard dan
/// scan dari foto/screenshot. Salah satu callback null = ikon nonaktif.
class OcrFieldActions extends StatelessWidget {
  const OcrFieldActions({
    super.key,
    required this.onPaste,
    required this.onScan,
  });

  final VoidCallback? onPaste;
  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onPaste,
          tooltip: 'Tempel dari clipboard',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.content_paste_rounded, size: 20),
        ),
        IconButton(
          onPressed: onScan,
          tooltip: 'Scan dari foto atau screenshot',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.document_scanner_outlined, size: 20),
        ),
      ],
    );
  }
}

/// Ikon kecil untuk suffixIcon TextField: scan satu field.
class OcrScanIconButton extends StatelessWidget {
  const OcrScanIconButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Scan dari foto atau screenshot',
  });

  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: const Icon(Icons.document_scanner_outlined, size: 20),
    );
  }
}

/// Tombol utama: scan semua field sekaligus.
class OcrScanMainButton extends StatelessWidget {
  const OcrScanMainButton({
    super.key,
    required this.onPressed,
    this.label = 'Scan dari foto atau screenshot',
  });

  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.document_scanner_outlined, size: 20),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.primaryColor,
          side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.6)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }
}

/// Keluaran bottom sheet.
/// - [values]: nilai yang dicentang pengguna (kosong kalau [retry]/[manual]).
/// - [retry]: pengguna minta memilih/scan gambar lagi.
/// - [manual]: pengguna minta memilih baris langsung dari gambar yang sama.
class OcrSheetResult {
  const OcrSheetResult({
    this.values = const {},
    this.retry = false,
    this.manual = false,
  });

  final Map<OcrFieldType, String> values;
  final bool retry;
  final bool manual;
}

/// Tampilkan hasil OCR untuk dikonfirmasi. Mengembalikan null kalau ditutup
/// tanpa memilih.
///
/// [results] memuat kunci untuk setiap jenis yang dicari (daftar kosong =
/// tidak ditemukan). [currentValues] adalah isi field di form saat ini,
/// supaya nilai yang sudah ada tidak ditimpa diam-diam.
///
/// [canPickManual] menampilkan aksi "Pilih dari gambar". [preChecked]
/// adalah jenis yang langsung tercentang (hasil pilihan manual pengguna).
Future<OcrSheetResult?> showOcrResultSheet(
  BuildContext context, {
  required Map<OcrFieldType, List<OcrResult>> results,
  Map<OcrFieldType, String> currentValues = const {},
  bool allowRetry = true,
  bool canPickManual = false,
  Set<OcrFieldType> preChecked = const {},
  String bidang = 'akomodasi',
}) {
  return showAppSheet<OcrSheetResult>(
    context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _OcrResultSheet(
      results: results,
      currentValues: currentValues,
      allowRetry: allowRetry,
      canPickManual: canPickManual,
      preChecked: preChecked,
      bidang: bidang,
    ),
  );
}

class _OcrResultSheet extends StatefulWidget {
  const _OcrResultSheet({
    required this.results,
    required this.currentValues,
    required this.allowRetry,
    required this.canPickManual,
    required this.preChecked,
    required this.bidang,
  });

  final Map<OcrFieldType, List<OcrResult>> results;
  final Map<OcrFieldType, String> currentValues;
  final bool allowRetry;
  final bool canPickManual;
  final Set<OcrFieldType> preChecked;
  final String bidang;

  @override
  State<_OcrResultSheet> createState() => _OcrResultSheetState();
}

class _OcrResultSheetState extends State<_OcrResultSheet> {
  late final List<OcrFieldType> _types;
  final Map<OcrFieldType, TextEditingController> _ctrls = {};
  final Map<OcrFieldType, int> _picked = {};
  final Map<OcrFieldType, bool> _checked = {};

  @override
  void initState() {
    super.initState();
    _types = OcrFieldType.values.where(widget.results.containsKey).toList();

    for (final t in _types) {
      final List<OcrResult> cands = widget.results[t] ?? const [];
      if (cands.isEmpty) continue;

      final TextEditingController c = TextEditingController(
        text: cands.first.value,
      );
      c.addListener(() {
        if (mounted) setState(() {});
      });
      _ctrls[t] = c;
      _picked[t] = 0;
      // Tercentang otomatis kalau pengguna baru memilihnya manual dari
      // gambar, atau kalau: kandidat tunggal, tanpa peringatan, dan field
      // di form masih kosong.
      _checked[t] =
          widget.preChecked.contains(t) ||
          (cands.length == 1 && cands.first.isClean && _current(t).isEmpty);
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _current(OcrFieldType t) => (widget.currentValues[t] ?? '').trim();

  bool _isApplicable(OcrFieldType t) =>
      _checked[t] == true && (_ctrls[t]?.text.isNotEmpty ?? false);

  void _apply() {
    final Map<OcrFieldType, String> values = {
      for (final t in _types)
        if (_isApplicable(t)) t: _ctrls[t]!.text.trim(),
    };
    Navigator.of(context).pop(OcrSheetResult(values: values));
  }

  void _retry() => Navigator.of(context).pop(const OcrSheetResult(retry: true));

  void _pickManual() =>
      Navigator.of(context).pop(const OcrSheetResult(manual: true));

  /// Peringatan dihitung ulang dari teks yang sedang tampil, jadi ikut
  /// berubah saat pengguna mengedit.
  List<OcrWarning> _liveWarnings(
    OcrFieldType t,
    String text, {
    required bool noLabel,
  }) {
    final List<OcrWarning> w = [];
    if (text.isNotEmpty && text.length != t.expectedLength) {
      w.add(OcrWarning.unusualLength);
    }
    if (t == OcrFieldType.kbli &&
        text.length == 5 &&
        !KbliConstants.isDiizinkan(text, bidang: widget.bidang)) {
      w.add(OcrWarning.notInAllowedList);
    }
    if (noLabel) w.add(OcrWarning.noLabel);
    return w;
  }

  static String _group(String s, OcrFieldType t) {
    if (t == OcrFieldType.nku && s.length == 21) {
      return '${s.substring(0, 6)}-${s.substring(6, 10)}-'
          '${s.substring(10, 14)}-${s.substring(14, 18)}-${s.substring(18)}';
    }
    if (s.length <= 6) return s;
    final StringBuffer b = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && i % 4 == 0) b.write(' ');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasAny = _ctrls.isNotEmpty;
    final int count = _types.where(_isApplicable).length;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hasil scan',
                  style: TextStyle(
                    fontSize: AppTheme.fontJudulHalaman,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textColor(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cocokkan angka dengan sumbernya sebelum dipakai.',
                  style: TextStyle(
                    fontSize: AppTheme.fontIsiKecil,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(
                children: hasAny
                    ? [for (final t in _types) _fieldCard(t)]
                    : [_emptyState()],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: hasAny ? _actionBar(count) : _emptyActions(),
          ),
        ],
      ),
    );
  }

  Widget _actionBar(int count) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.canPickManual)
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: _pickManual,
              icon: const Icon(Icons.touch_app_outlined, size: 18),
              label: const Text('Salah angka? Pilih dari gambar'),
            ),
          ),
        Row(
          children: [
            if (widget.allowRetry) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _retry,
                  child: const Text('Scan ulang'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: count > 0 ? _apply : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                ),
                child: Text(count > 0 ? 'Pakai ($count)' : 'Pakai'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _emptyActions() {
    if (!widget.canPickManual) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _retry,
          style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryColor),
          icon: const Icon(Icons.image_search_outlined),
          label: const Text('Pilih gambar lagi'),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _pickManual,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            icon: const Icon(Icons.touch_app_outlined),
            label: const Text('Pilih dari gambar'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _retry,
            icon: const Icon(Icons.image_search_outlined),
            label: const Text('Pilih gambar lagi'),
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 8),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 40,
            color: AppTheme.textSecondary(context),
          ),
          const SizedBox(height: 10),
          Text(
            'Tidak ada angka yang terbaca.',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.textColor(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.canPickManual
                ? 'Pilih barisnya langsung dari gambar, atau ganti gambar.'
                : 'Coba gambar yang lebih jelas, atau potong ke area angka saja.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTheme.fontIsiKecil,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _notFoundCard(OcrFieldType t) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.remove_circle_outline,
            size: 20,
            color: AppTheme.textSecondary(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${t.displayName}: tidak ditemukan di gambar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTheme.fontIsi,
                    color: AppTheme.textColor(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Isi form tidak diubah, isi manual kalau perlu.',
                  style: TextStyle(
                    fontSize: AppTheme.fontKeterangan,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldCard(OcrFieldType t) {
    final List<OcrResult> cands = widget.results[t] ?? const [];
    if (cands.isEmpty) return _notFoundCard(t);

    final TextEditingController ctrl = _ctrls[t]!;
    final String text = ctrl.text;
    final OcrResult picked = cands[_picked[t]!];
    final bool untouched = text == picked.value;
    final OcrResult live = OcrResult(
      type: t,
      value: text,
      foundByLabel: untouched ? picked.foundByLabel : true,
      warnings: _liveWarnings(
        t,
        text,
        noLabel: untouched && !picked.foundByLabel,
      ),
    );
    final String current = _current(t);
    final bool lengthOff = text.isNotEmpty && text.length != t.expectedLength;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(6, 8, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: live.hasWarning ? AppTheme.amber : AppTheme.border(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: _checked[t],
                onChanged: (v) => setState(() => _checked[t] = v ?? false),
              ),
              Text(
                t.displayName,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor(context),
                ),
              ),
              const Spacer(),
              Text(
                '${text.length} digit',
                style: TextStyle(
                  fontSize: AppTheme.fontIsiKecil,
                  fontWeight: FontWeight.w700,
                  color: lengthOff
                      ? AppTheme.amberDark
                      : AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (current.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      current == text
                          ? 'Sama dengan isi form saat ini.'
                          : 'Isi form saat ini: ${_group(current, t)}. '
                                'Centang untuk menimpa.',
                      style: TextStyle(
                        fontSize: AppTheme.fontKeterangan,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ),
                if (cands.length > 1) ...[
                  Text(
                    'Ditemukan ${cands.length} kandidat, pilih satu:',
                    style: TextStyle(
                      fontSize: AppTheme.fontKeterangan,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (int i = 0; i < cands.length; i++)
                        ChoiceChip(
                          label: Text(cands[i].value),
                          avatar: cands[i].hasWarning
                              ? const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: AppTheme.amberDark,
                                )
                              : null,
                          selected: _picked[t] == i,
                          onSelected: (_) => setState(() {
                            _picked[t] = i;
                            ctrl.text = cands[i].value;
                            _checked[t] = true;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  text.isEmpty ? '-' : _group(text, t),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: AppTheme.textColor(context),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() => _checked[t] = true),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Ubah jika perlu',
                    border: OutlineInputBorder(),
                  ),
                ),
                for (final String msg in live.warningMessages)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: AppTheme.amberDark,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            msg,
                            style: const TextStyle(
                              fontSize: AppTheme.fontIsiKecil,
                              color: AppTheme.amberDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
