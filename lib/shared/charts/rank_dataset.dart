import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';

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