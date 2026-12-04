import 'package:ipardasbor/shared/utils/formatters.dart' show namaBulan;
import 'package:ipardasbor/shared/utils/json_parse.dart';
import 'package:ipardasbor/shared/utils/query_params.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart' show OpsiPilihan;

/// Opsi filter dari server: kunci -> daftar nilai. Bentuknya sama untuk
/// semua dashboard operasional, hanya kuncinya yang berbeda.
typedef FilterOptionsMap = Map<String, List<String>>;

FilterOptionsMap parseFilterOptions(dynamic json) => <String, List<String>>{
  for (final MapEntry<String, dynamic> e in asMap(json).entries)
    e.key: asStringList(e.value),
};

/// Satu kolom filter dashboard.
///
/// [key] = nama parameter query (`tahun[0]=...`). [optionsKey] = kunci opsinya
/// di respons /filters; kosong berarti sama dengan [key] (beberapa dashboard
/// berbeda, mis. query `nama_pintu` tetapi opsi `pintu`).
class FilterField {
  const FilterField(
    this.key,
    this.label, {
    this.optionsKey,
    this.fullWidth = false,
  }) : isBulan = false;

  /// Kolom bulan: opsinya tetap (Januari-Desember), nilai "1".."12".
  const FilterField.bulan()
    : key = 'bulan',
      label = 'Bulan',
      optionsKey = null,
      fullWidth = false,
      isBulan = true;

  final String key;
  final String label;
  final String? optionsKey;

  /// true = kolom selebar baris; false = dua kolom per baris.
  final bool fullWidth;
  final bool isBulan;

  List<OpsiPilihan> opsi(FilterOptionsMap options) {
    if (isBulan) {
      return <OpsiPilihan>[
        for (int i = 0; i < namaBulan.length; i++)
          OpsiPilihan('${i + 1}', namaBulan[i]),
      ];
    }
    return <OpsiPilihan>[
      for (final String v in options[optionsKey ?? key] ?? const <String>[])
        OpsiPilihan(v, v),
    ];
  }

  /// Teks chip filter aktif.
  String chipLabel(String value) {
    if (isBulan) {
      final int? n = int.tryParse(value);
      return n != null && n >= 1 && n <= 12 ? namaBulan[n - 1] : value;
    }
    return key == 'tahun' ? 'Tahun $value' : value;
  }
}

/// Pilihan semua kolom sekaligus. Immutable; ubah lewat [set].
class FieldFilter {
  const FieldFilter([this.values = const <String, List<String>>{}]);

  final Map<String, List<String>> values;

  List<String> of(String key) => values[key] ?? const <String>[];

  FieldFilter set(String key, List<String> v) =>
      FieldFilter(<String, List<String>>{...values, key: v});

  /// Jumlah kolom yang terisi (untuk badge tombol filter).
  int get activeCount =>
      values.values.where((List<String> v) => v.isNotEmpty).length;

  Map<String, String> toQueryParams() => indexedQuery(values);
}