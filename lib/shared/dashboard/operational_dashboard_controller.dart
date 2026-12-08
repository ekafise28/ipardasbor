import 'package:flutter/foundation.dart';
import 'package:ipardasbor/core/api/api_client.dart';
import 'package:ipardasbor/core/api/api_exception.dart' show pesanErrorRamah;
import 'package:ipardasbor/shared/utils/formatters.dart' show namaBulan;
import 'package:ipardasbor/shared/utils/json_parse.dart';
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

/// Konfigurasi satu dashboard operasional. Halaman cukup mengisi ini.
class OperationalDashboardSpec<D> {
  OperationalDashboardSpec({
    required this.title,
    required this.heroTitle,
    required this.heroDescription,
    required this.filtersEndpoint,
    required this.dataEndpoint,
    required this.fields,
    required this.parse,
    required this.statusOf,
    this.subtitle = 'Dashboard Operasional',
    this.filterSubtitle =
        'Seluruh kartu, grafik, dan tabel mengikuti filter aktif.',
    this.kpiCount = 3,
  });

  final String title;
  final String subtitle;
  final String heroTitle;
  final String heroDescription;
  final String filterSubtitle;
  final String filtersEndpoint;
  final String dataEndpoint;
  final List<FilterField> fields;

  /// Mengubah isi kunci "data" menjadi model dashboard.
  final D Function(Map<String, dynamic> json) parse;

  /// Teks status di hero setelah data ada.
  final String Function(D data) statusOf;
  final int kpiCount;
}

/// State dan pemuatan data dashboard operasional: opsi filter dimuat dulu
/// (tahun terbaru otomatis terpilih), lalu data. Jawaban permintaan lama
/// diabaikan lewat penomoran permintaan.
class OperationalDashboardController<D> extends ChangeNotifier {
  OperationalDashboardController(
    this.spec, {
    required this.onError,
    ApiClient? api,
  }) : _api = api ?? ApiClient.shared;

  final OperationalDashboardSpec<D> spec;
  final void Function(String message) onError;
  final ApiClient _api;

  FieldFilter filter = const FieldFilter();
  FilterOptionsMap options = const <String, List<String>>{};
  D? data;
  bool loading = false;

  bool _optionsLoaded = false; // false -> dicoba lagi saat tarik-refresh
  int _requestId = 0;
  bool _disposed = false;

  String? get _tahunTerbaru {
    final List<String>? t = options['tahun'];
    return t == null || t.isEmpty ? null : t.first;
  }

  String get statusText {
    final D? d = data;
    if (d == null) {
      return loading
          ? 'Mohon ditunggu, data sedang dimuat...'
          : 'Data belum berhasil dimuat';
    }
    return spec.statusOf(d);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> start() async {
    await _loadOptions();
    if (_disposed) return;
    await load();
  }

  Future<void> refresh() async {
    await _loadOptions();
    await load();
  }

  Future<void> _loadOptions() async {
    if (_optionsLoaded) return;
    try {
      final dynamic json = await _api.get(spec.filtersEndpoint);
      if (_disposed) return;
      options = parseFilterOptions(asData(json));
      _optionsLoaded = true;
      final String? terbaru = _tahunTerbaru;
      if (filter.of('tahun').isEmpty && terbaru != null) {
        filter = filter.set('tahun', <String>[terbaru]);
      }
      _notify();
    } catch (e) {
      if (_disposed) return;
      onError(
        pesanErrorRamah(e, fallback: 'Opsi filter belum berhasil dimuat.'),
      );
    }
  }

  Future<void> load() async {
    final int id = ++_requestId;
    loading = true;
    _notify();

    try {
      final dynamic json = await _api.get(
        spec.dataEndpoint,
        queryParameters: filter.toQueryParams(),
      );
      if (_disposed || id != _requestId) return; // jawaban usang
      data = spec.parse(asData(json));
    } catch (e) {
      if (_disposed || id != _requestId) return;
      onError(
        pesanErrorRamah(e, fallback: 'Dashboard gagal dimuat. Coba kembali.'),
      );
    } finally {
      if (!_disposed && id == _requestId) {
        loading = false;
        _notify();
      }
    }
  }

  /// Mengubah pilihan tanpa memuat (untuk panel dengan tombol Terapkan).
  void setFilter(FieldFilter f) {
    filter = f;
    _notify();
  }

  /// Memuat data; [f] diisi bila pilihan baru ikut diterapkan.
  Future<void> apply([FieldFilter? f]) {
    if (f != null) filter = f;
    return load();
  }

  /// Kembali ke default: hanya tahun terbaru.
  Future<void> reset() {
    final String? terbaru = _tahunTerbaru;
    filter = FieldFilter(
      terbaru == null
          ? const <String, List<String>>{}
          : <String, List<String>>{
              'tahun': <String>[terbaru],
            },
    );
    return load();
  }
}
