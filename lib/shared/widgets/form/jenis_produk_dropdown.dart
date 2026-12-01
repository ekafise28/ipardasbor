import 'package:flutter/material.dart';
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
