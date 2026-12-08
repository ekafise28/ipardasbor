import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/models/chart_series.dart';

enum RankSort {
  terbesar('Terbesar'),
  terkecil('Terkecil'),
  az('Nama A → Z'),
  za('Nama Z → A');

  const RankSort(this.label);
  final String label;
}

enum RankChartShape {
  daftar('Daftar', Icons.view_list_rounded),
  horizontal('Batang', Icons.align_horizontal_left_rounded),
  vertikal('Vertikal', Icons.bar_chart_rounded),
  tumpuk('Tumpuk', Icons.stacked_bar_chart_rounded),
  donat('Donat', Icons.donut_large_rounded);

  const RankChartShape(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// State tampilan halaman rincian. Hanya hidup di memori.
@immutable
class RankOptions {
  const RankOptions({
    this.sort = RankSort.terbesar,
    this.query = '',
    this.hideZero = false,
    this.hiddenSeries = const <int>{},
    this.pilihan = const <String>{},
    this.shape = RankChartShape.daftar,
  });

  final RankSort sort;
  final String query;
  final bool hideZero;
  final Set<int> hiddenSeries;

  /// Item yang dipilih untuk grafik. Kosong = otomatis.
  final Set<String> pilihan;
  final RankChartShape shape;

  /// Tabel hanya memakai pencarian dan sembunyikan nol.
  RankOptions untukTabel() => RankOptions(query: query, hideZero: hideZero);

  RankOptions clearFilters() => RankOptions(sort: sort, shape: shape);

  RankOptions copyWith({
    RankSort? sort,
    String? query,
    bool? hideZero,
    Set<int>? hiddenSeries,
    Set<String>? pilihan,
    RankChartShape? shape,
  }) {
    return RankOptions(
      sort: sort ?? this.sort,
      query: query ?? this.query,
      hideZero: hideZero ?? this.hideZero,
      hiddenSeries: hiddenSeries ?? this.hiddenSeries,
      pilihan: pilihan ?? this.pilihan,
      shape: shape ?? this.shape,
    );
  }
}

/// Spesifikasi satu kartu grafik/tabel peringkat. Dashboard mana pun cukup
/// mengubah datanya ke bentuk ini untuk memakai halaman rincian bersama.
class RankDataset {
  const RankDataset({
    required this.title,
    required this.subtitle,
    required this.data,
    required this.columns,
    required this.rows,
    this.columnColors,
    this.columnFormats,
    this.itemLabel = 'kabupaten/kota',
    this.komposisi = true,
    this.shapeAwal = RankChartShape.daftar,
    this.sortAwal = RankSort.terbesar,
  });

  /// Satu kategori nilai per item (peringkat, komposisi). Baris tabel
  /// berisi angka mentah; tampilannya diatur [format].
  factory RankDataset.satuSeri({
    required String title,
    required String subtitle,
    required String itemLabel,
    required String itemHeader,
    required String valueHeader,
    required List<String> labels,
    required List<double> values,
    Color color = AppTheme.chartBar,
    ValueFormat? format,
    bool komposisi = true,
    RankChartShape shapeAwal = RankChartShape.daftar,
    RankSort sortAwal = RankSort.terbesar,
  }) {
    String mentah(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

    return RankDataset(
      title: title,
      subtitle: subtitle,
      itemLabel: itemLabel,
      data: ChartSeriesData(
        labels: labels,
        series: <BarSeries>[
          BarSeries(
            name: valueHeader,
            color: color,
            values: values,
            bisaDijumlah: komposisi,
            format: format,
          ),
        ],
      ),
      columns: <String>[itemHeader, valueHeader],
      rows: <List<String>>[
        for (int i = 0; i < labels.length; i++)
          <String>[labels[i], mentah(values[i])],
      ],
      columnColors: <Color?>[null, color],
      columnFormats: <ValueFormat?>[null, format],
      komposisi: komposisi,
      shapeAwal: shapeAwal,
      sortAwal: sortAwal,
    );
  }

  final String title;
  final String subtitle;

  /// Label (satu per wilayah/item) dan seri nilainya.
  final ChartSeriesData data;

  /// Kolom dan baris tabel; kolom pertama harus sama dengan label di [data].
  /// Isi sel angka boleh mentah ("85.23"); lihat [columnFormats].
  final List<String> columns;
  final List<List<String>> rows;

  /// Warna batang mini di tabel per kolom (lihat DashboardDataTable).
  final List<Color?>? columnColors;

  /// Format tampilan sel angka per kolom (indeks sama dengan [columns]).
  /// Null atau elemen null = angka bulat dengan titik ribuan.
  final List<ValueFormat?>? columnFormats;

  /// Kata benda item, mis. "kabupaten/kota" atau "jenis produk".
  final String itemLabel;

  /// true = nilai adalah bagian dari total yang boleh dijumlahkan antar-item
  /// (jumlah usaha, kunjungan). false = tidak (persentase): total dan donat
  /// tidak ditampilkan.
  final bool komposisi;

  /// Bentuk dan urutan saat halaman rincian dibuka.
  final RankChartShape shapeAwal;
  final RankSort sortAwal;

  bool get hasChart => data.labels.isNotEmpty && data.series.isNotEmpty;

  RankOptions get opsiAwal => RankOptions(shape: shapeAwal, sort: sortAwal);

  /// Apakah [shape] bisa dipilih untuk data ini.
  bool menyediakan(RankChartShape shape) {
    switch (shape) {
      case RankChartShape.tumpuk:
        return data.series.length > 1 && data.series.bolehDijumlah;
      case RankChartShape.donat:
        return komposisi && data.series.bolehDijumlah;
      case RankChartShape.daftar:
      case RankChartShape.horizontal:
      case RankChartShape.vertikal:
        return true;
    }
  }
}

/// Batas item pada grafik.
const int kMaksItemGrafik = 15;

class RankRow {
  const RankRow({required this.label, required this.values});

  final String label;

  /// Nilai semua seri, termasuk yang disembunyikan.
  final List<double> values;
}

class RankResult {
  const RankResult({
    required this.rows,
    required this.totalMatching,
    required this.visible,
  });

  final List<RankRow> rows;
  final int totalMatching;
  final List<int> visible;
}

RankResult processRank(RankDataset dataset, RankOptions options, {int? batas}) {
  final List<BarSeries> series = dataset.data.series;
  final List<String> labels = dataset.data.labels;

  List<int> visible = <int>[
    for (int i = 0; i < series.length; i++)
      if (!options.hiddenSeries.contains(i)) i,
  ];
  if (visible.isEmpty) {
    visible = <int>[for (int i = 0; i < series.length; i++) i];
  }

  final List<BarSeries> tampak = <BarSeries>[
    for (final int i in visible) series[i],
  ];

  double jumlah(RankRow r) =>
      tampak.nilaiUrut(<double>[for (final int i in visible) r.values[i]]);

  final String q = options.query.trim().toLowerCase();

  final List<RankRow> cocok =
      <RankRow>[
        for (int i = 0; i < labels.length; i++)
          RankRow(
            label: labels[i],
            values: <double>[
              for (final BarSeries s in series)
                i < s.values.length ? s.values[i] : 0.0,
            ],
          ),
      ].where((RankRow r) {
        if (q.isNotEmpty && !r.label.toLowerCase().contains(q)) return false;
        if (options.pilihan.isNotEmpty && !options.pilihan.contains(r.label)) {
          return false;
        }
        return !(options.hideZero && jumlah(r) <= 0);
      }).toList();

  int nama(RankRow a, RankRow b) =>
      a.label.toLowerCase().compareTo(b.label.toLowerCase());

  cocok.sort((RankRow a, RankRow b) {
    final int c = switch (options.sort) {
      RankSort.terbesar => jumlah(b).compareTo(jumlah(a)),
      RankSort.terkecil => jumlah(a).compareTo(jumlah(b)),
      RankSort.az => nama(a, b),
      RankSort.za => nama(b, a),
    };
    return c != 0 ? c : nama(a, b);
  });

  final List<RankRow> tampil = batas == null || options.pilihan.isNotEmpty
      ? cocok
      : cocok.take(batas).toList();

  return RankResult(
    rows: tampil,
    totalMatching: cocok.length,
    visible: visible,
  );
}
