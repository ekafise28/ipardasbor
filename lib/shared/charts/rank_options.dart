import 'package:flutter/material.dart';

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
