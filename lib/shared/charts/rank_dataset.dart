import 'package:flutter/material.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';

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
    this.sebagian = false,
    this.itemLabel = 'kabupaten/kota',
  });

  final String title;
  final String subtitle;

  /// Label (satu per wilayah/item) dan seri nilainya.
  final ChartSeriesData data;

  /// Kolom dan baris tabel; kolom pertama harus sama dengan label di [data].
  final List<String> columns;
  final List<List<String>> rows;

  /// Warna batang mini di tabel per kolom (lihat DashboardDataTable).
  final List<Color?>? columnColors;

  /// true = nilai utama adalah persentase satu seri terhadap jumlah semua
  /// seri di baris itu (mis. memiliki NIB). false = jumlah mentah satu seri.
  final bool sebagian;

  /// Kata benda item, mis. "kabupaten/kota" atau "jenis produk".
  final String itemLabel;

  bool get hasChart => data.labels.isNotEmpty && data.series.isNotEmpty;
}