import 'package:flutter/foundation.dart' show listEquals;
import 'package:ipardasbor/core/api/api_client.dart';
import 'package:ipardasbor/shared/utils/json_parse.dart' show asData;
import 'package:ipardasbor/shared/widgets/list_filters.dart' show FilterOptions;

/// Filter halaman laporan BPS. Tahun, provinsi, dan (opsional) pintu masuk
/// multi-pilih, dikirim "A|B". Tahun kosong = server memakai tahun terbaru;
/// provinsi/pintu kosong = semua.
///
/// [defaultProvinsi] adalah provinsi saat halaman dibuka dan saat Reset
/// (Bintang: INDONESIA, lainnya: kosong = semua).
class TahunProvinsiFilter {
  const TahunProvinsiFilter({
    this.tahun = const <int>[],
    this.provinsi = const <String>[],
    this.pintuMasuk = const <String>[],
    this.perPage = 10,
    this.defaultProvinsi = const <String>[],
  });

  /// Filter awal dengan [provinsi] sebagai default (juga untuk Reset).
  const TahunProvinsiFilter.denganDefault(List<String> provinsi)
    : tahun = const <int>[],
      provinsi = provinsi,
      pintuMasuk = const <String>[],
      perPage = 10,
      defaultProvinsi = provinsi;

  final List<int> tahun;
  final List<String> provinsi;
  final List<String> pintuMasuk;
  final int perPage;
  final List<String> defaultProvinsi;

  /// Jumlah kelompok filter yang berbeda dari default (untuk badge tombol).
  int get jumlahFilterSheet =>
      (tahun.isNotEmpty ? 1 : 0) +
      (pintuMasuk.isNotEmpty ? 1 : 0) +
      (listEquals(provinsi, defaultProvinsi) ? 0 : 1);

  bool get hasActiveFilter => jumlahFilterSheet > 0;

  /// Kembali ke default, ukuran halaman dipertahankan.
  TahunProvinsiFilter reset() => TahunProvinsiFilter(
    provinsi: defaultProvinsi,
    perPage: perPage,
    defaultProvinsi: defaultProvinsi,
  );

  TahunProvinsiFilter copyWith({
    List<int>? tahun,
    List<String>? provinsi,
    List<String>? pintuMasuk,
    int? perPage,
  }) => TahunProvinsiFilter(
    tahun: tahun ?? this.tahun,
    provinsi: provinsi ?? this.provinsi,
    pintuMasuk: pintuMasuk ?? this.pintuMasuk,
    perPage: perPage ?? this.perPage,
    defaultProvinsi: defaultProvinsi,
  );

  /// Nilai kosong dibuang oleh ApiClient, jadi `pintu_masuk` aman dikirim
  /// juga oleh halaman yang tidak memakainya.
  Map<String, dynamic> toQueryParameters(int page) => <String, dynamic>{
    'page': page,
    'per_page': perPage,
    'tahun': tahun.join('|'),
    'provinsi': provinsi.join('|'),
    'pintu_masuk': pintuMasuk.join('|'),
  };
}

/// Akses API laporan BPS berhalaman: satu endpoint data dan satu endpoint
/// opsi filter. [parse] mengubah isi kunci "data" menjadi hasil halaman.
/// Melempar ApiException; tangkap di UI.
class PagedReportService<R> {
  PagedReportService({
    required this.endpoint,
    required this.filtersEndpoint,
    required this.parse,
    ApiClient? apiClient,
  }) : _api = apiClient ?? ApiClient.shared;

  final String endpoint;
  final String filtersEndpoint;
  final R Function(Map<String, dynamic> json) parse;
  final ApiClient _api;

  Future<R> fetch({required TahunProvinsiFilter filter, int page = 1}) async {
    final dynamic r = await _api.get(
      endpoint,
      queryParameters: filter.toQueryParameters(page),
    );
    return parse(asData(r));
  }

  Future<FilterOptions> fetchOptions() async {
    final dynamic r = await _api.get(filtersEndpoint);
    return FilterOptions.fromJson(asData(r));
  }
}
