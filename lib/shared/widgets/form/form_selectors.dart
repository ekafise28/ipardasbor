import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/constants/ota_platform_constants.dart';
import 'package:ipardasbor/shared/utils/form_utils.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';

/// "55105 - Hotel Bintang 1". Kode KBLI selalu 5 digit. Nilai lama berupa
/// teks (mis. "Hotel") dan label API yang sudah berformat "kode - nama"
/// tampil apa adanya.
String labelJenisProduk(String key, String value) {
  if (!RegExp(r'^\d{5}$').hasMatch(key)) return value;
  return value.startsWith(key) ? value : '$key - $value';
}

/// Dropdown Jenis Produk yang dipakai form Non-OSS dan OSS.
class JenisProdukDropdown extends StatelessWidget {
  const JenisProdukDropdown({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label = 'Jenis Produk *',
  });

  final String label;
  final List<MapEntry<String, String>> options;

  /// Kode jenis produk terpilih; '' berarti belum dipilih.
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final List<MapEntry<String, String>> opsi =
        List<MapEntry<String, String>>.of(options);

    // Nilai tersimpan (draft/edit) yang tidak ada di daftar tetap
    // ditampilkan, supaya dropdown tidak error dan nilainya tidak hilang.
    if (value.isNotEmpty && !opsi.any((e) => e.key == value)) {
      opsi.add(MapEntry(value, value));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PickerFormField<String>(
        label: label,
        icon: Icons.category_outlined,
        value: value.isEmpty ? null : value,
        options: <(String, String)>[
          for (final MapEntry<String, String> e in opsi)
            (e.key, labelJenisProduk(e.key, e.value)),
        ],
        onChanged: (String? v) => onChanged(v ?? ''),
        wajib: true,
      ),
    );
  }
}

/// Pemilih platform OTA: daftar checkbox vertikal, dan tiap platform yang
/// dicentang menampilkan satu field URL tepat di bawahnya.
///
/// Data: `Map<String, List<String>>` key platform -> daftar URL. Satu platform
/// satu URL, jadi widget hanya membaca dan menulis URL pertama.
///
/// Input "Nama OTA Lainnya" hanya muncul kalau [onLainnyaChanged] diisi dan
/// platform 'lainnya' dipilih (Tahap 1 dan Non-OSS). Akomodasi (Tahap 2)
/// tidak mengisinya, sama seperti form web.
class OtaPlatformSelector extends StatefulWidget {
  const OtaPlatformSelector({
    super.key,
    required this.urls,
    required this.onChanged,
    this.lainnyaNama,
    this.onLainnyaChanged,
  });

  final Map<String, List<String>> urls;
  final ValueChanged<Map<String, List<String>>> onChanged;

  /// Nilai awal "Nama OTA Lainnya" (dipakai sekali saat widget dibuat).
  final String? lainnyaNama;
  final ValueChanged<String>? onLainnyaChanged;

  @override
  State<OtaPlatformSelector> createState() => _OtaPlatformSelectorState();
}

class _OtaPlatformSelectorState extends State<OtaPlatformSelector> {
  late final TextEditingController _lainnyaCtrl = TextEditingController(
    text: widget.lainnyaNama ?? '',
  );

  @override
  void dispose() {
    _lainnyaCtrl.dispose();
    super.dispose();
  }

  void _toggle(String key, bool pilih) {
    final Map<String, List<String>> next = Map<String, List<String>>.from(
      widget.urls,
    );
    if (pilih) {
      next[key] = <String>[''];
    } else {
      next.remove(key);
    }
    widget.onChanged(next);
  }

  void _setUrl(String key, String value) {
    final Map<String, List<String>> next = Map<String, List<String>>.from(
      widget.urls,
    );
    next[key] = <String>[value];
    widget.onChanged(next);
  }

  InputDecoration _decoration(String label, String hint, IconData icon) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppTheme.scaffoldColorDynamic(context),
      prefixIcon: Icon(icon, size: 20),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: OtaPlatform.labels.entries.map((entry) {
        final bool selected = widget.urls.containsKey(entry.key);
        final List<String> daftarUrl = widget.urls[entry.key] ?? const [];
        final String urlSaatIni = daftarUrl.isNotEmpty ? daftarUrl.first : '';

        return Column(
          key: ValueKey<String>(entry.key),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckboxListTile.adaptive(
              activeColor: AppTheme.primaryColor,
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                entry.value,
                style: TextStyle(
                  fontSize: AppTheme.fontIsi,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textColor(context),
                ),
              ),
              value: selected,
              onChanged: (bool? v) => _toggle(entry.key, v == true),
            ),
            if (selected) ...[
              if (entry.key == OtaPlatform.lainnya &&
                  widget.onLainnyaChanged != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextFormField(
                    key: const ValueKey<String>('ota_lainnya_nama'),
                    controller: _lainnyaCtrl,
                    decoration: _decoration(
                      'Nama OTA Lainnya *',
                      'Nama platform',
                      Icons.edit_outlined,
                    ),
                    validator: (String? v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi.' : null,
                    onChanged: widget.onLainnyaChanged,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  key: ValueKey<String>('ota_url_${entry.key}'),
                  initialValue: urlSaatIni,
                  decoration: _decoration(
                    'URL listing ${entry.value} *',
                    'https://...',
                    Icons.link_rounded,
                  ),
                  keyboardType: TextInputType.url,
                  validator: (String? v) => FormValidators.url(v, wajib: true),
                  onChanged: (String v) => _setUrl(entry.key, v),
                ),
              ),
            ],
          ],
        );
      }).toList(),
    );
  }
}

/// Selector status ketidaksesuaian/hasil pengawasan - multi-pilih
/// (checkbox). Generik: dipakai OSS (status ketidaksesuaian validasi) dan
/// Non-OSS (status hasil pengawasan sesuai kondisi NIB), dengan [options]
/// dan [keteranganKey] berbeda untuk masing-masing.
class StatusKetidaksesuaianSelector extends StatelessWidget {
  const StatusKetidaksesuaianSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.keteranganLainnya,
    required this.onKeteranganChanged,
    this.keteranganKey = 'LAINNYA',
    this.keteranganLabel = 'Keterangan Lainnya *',
  });

  /// Kunci -> label yang ditampilkan sebagai checkbox.
  final Map<String, String> options;

  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  /// Kunci di [options] yang memunculkan field Keterangan (wajib diisi).
  final String keteranganKey;
  final String keteranganLainnya;
  final ValueChanged<String> onKeteranganChanged;
  final String keteranganLabel;

  /// Status Hasil Pengawasan OSS - muncul hanya saat hasil validasi
  /// TIDAK_VALID. Disimpan ke kolom status_ketidaksesuaian, persis
  /// mengikuti $statusList di OssValidasiLanjutanController (web).
  static const Map<String, String> ossStatusHasilOptions = {
    'NIB_ADA_KBLI_SESUAI_NKU_ADA_TIDAK_VALID':
        'NIB ada, KBLI Sesuai, NKU ada tetapi tidak valid',
    'KBLI_TIDAK_ADA': 'KBLI tidak ada',
    'NKU_TIDAK_ADA': 'NKU tidak ada',
    'KBLI_NKU_TIDAK_ADA': 'KBLI dan NKU tidak ada',
    'KBLI_TIDAK_SESUAI': 'KBLI tidak sesuai',
    'KBLI_PENDUKUNG': 'KBLI pendukung',
    'IZIN_BELUM_TERVERIFIKASI': 'Izin belum terbit/terverifikasi',
    'LAINNYA': 'Lainnya',
  };

  /// Status hasil pengawasan Non-OSS saat memiliki_nib == 'TIDAK TAHU'.
  /// Untuk 'TIDAK', hanya ada satu pilihan tetap (lihat non_oss_form_page).
  static const Map<String, String> nonOssTidakTahuOptions = {
    'TIDAK_BERTEMU_PEMILIK': 'Tidak Bertemu Pemilik',
    'PENGELOLA_TIDAK_BISA_MEMBERIKAN_DATA':
        'Pengelola Tidak Bisa Memberikan Data',
    'LAINNYA': 'Lainnya',
  };

  /// Kode yang tidak muncul sebagai pilihan di form tapi tetap ada di data
  /// (mis. status tetap Non-OSS saat memiliki_nib == 'TIDAK').
  static const Map<String, String> _labelTambahan = {
    'NIB_TIDAK_DITEMUKAN': 'Tidak Punya NIB',
  };

  /// Label tampilan untuk satu kode status, dari semua daftar di atas.
  /// Kode yang tidak dikenal ditampilkan apa adanya.
  static String labelDari(String kode) =>
      ossStatusHasilOptions[kode] ??
      nonOssTidakTahuOptions[kode] ??
      _labelTambahan[kode] ??
      kode;

  @override
  Widget build(BuildContext context) {
    final bool showKeterangan = selected.contains(keteranganKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.entries.map((entry) {
            final bool checked = selected.contains(entry.key);
            return FilterChip(
              label: Text(entry.value),
              selected: checked,
              onSelected: (v) {
                final next = List<String>.from(selected);
                if (v) {
                  next.add(entry.key);
                } else {
                  next.remove(entry.key);
                }
                onChanged(next);
              },
              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.14),
              checkmarkColor: AppTheme.tintForeground(
                context,
                AppTheme.primaryColor,
              ),
              labelStyle: TextStyle(
                fontSize: AppTheme.fontIsiKecil,
                fontWeight: FontWeight.w700,
                color: checked
                    ? AppTheme.tintForeground(context, AppTheme.primaryColor)
                    : AppTheme.textSecondary(context),
              ),
              side: BorderSide(
                color: checked
                    ? AppTheme.primaryColor
                    : AppTheme.border(context),
              ),
              backgroundColor: AppTheme.scaffoldColorDynamic(context),
            );
          }).toList(),
        ),
        if (showKeterangan) ...[
          const SizedBox(height: 12),
          TextFormField(
            initialValue: keteranganLainnya,
            decoration: InputDecoration(
              labelText: keteranganLabel,
              hintText: 'Jelaskan ketidaksesuaian lainnya',
              prefixIcon: const Icon(Icons.edit_note_rounded, size: 20),
            ),
            maxLines: 3,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Wajib diisi.' : null,
            onChanged: onKeteranganChanged,
          ),
        ],
      ],
    );
  }
}
