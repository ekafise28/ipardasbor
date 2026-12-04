// IndustriFilter: menyimpan pilihan filter yang sedang aktif.
// Padanan di web: fungsi getFilters() di JavaScript.
//
// Semua nilai disimpan sebagai String karena itu yang dikirim ke server.
// Objek ini "immutable" (tidak diubah setelah dibuat). Kalau ada perubahan,
// kita membuat objek baru lewat copyWith(). Ini pola standar Flutter.

import 'package:ipardasbor/shared/utils/query_params.dart';

class IndustriFilter {
  const IndustriFilter({
    this.tahun = const [],
    this.provinsi = const [],
    this.kota = const [],
    this.kbli = const [],
  });

  final List<String> tahun;
  final List<String> provinsi; // berisi ID provinsi
  final List<String> kota; // berisi ID kabupaten/kota
  final List<String> kbli;

  /// True jika tidak ada filter sama sekali ("Semua data").
  bool get isEmpty =>
      tahun.isEmpty && provinsi.isEmpty && kota.isEmpty && kbli.isEmpty;

  /// Membuat salinan dengan sebagian nilai diganti.
  /// Contoh: filter.copyWith(tahun: ['2025']) -> hanya tahun yang berubah.
  IndustriFilter copyWith({
    List<String>? tahun,
    List<String>? provinsi,
    List<String>? kota,
    List<String>? kbli,
  }) {
    return IndustriFilter(
      tahun: tahun ?? this.tahun,
      provinsi: provinsi ?? this.provinsi,
      kota: kota ?? this.kota,
      kbli: kbli ?? this.kbli,
    );
  }

  /// Untuk request POST /filter (dikirim sebagai JSON body).
  Map<String, dynamic> toJson() => {
    'tahun': tahun,
    'provinsi': provinsi,
    'kota': kota,
    'kbli': kbli,
  };

  /// Untuk request GET /summary (query string berindeks, lihat [indexedQuery]).
  Map<String, String> toQueryParams() => indexedQuery(<String, List<String>>{
    'tahun': tahun,
    'provinsi': provinsi,
    'kota': kota,
    'kbli': kbli,
  });
}
