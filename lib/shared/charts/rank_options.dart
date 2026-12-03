import 'package:flutter/material.dart';

/// Ukuran yang dipakai untuk mengurutkan.
enum RankSortBy { nilai, persen, nama }

/// Bentuk tampilan grafik.
enum RankChartShape { daftar, horizontal }

extension RankChartShapeX on RankChartShape {
  String get label {
    switch (this) {
      case RankChartShape.daftar:
        return 'Daftar';
      case RankChartShape.horizontal:
        return 'Batang';
    }
  }

  IconData get icon {
    switch (this) {
      case RankChartShape.daftar:
        return Icons.view_list_rounded;
      case RankChartShape.horizontal:
        return Icons.align_horizontal_left_rounded;
    }
  }
}

/// State tampilan halaman rincian. Hanya hidup di memori (reset tiap dibuka).
@immutable
class RankOptions {
  const RankOptions({
    this.sortBy = RankSortBy.nilai,
    this.sortSeries = 0,
    this.ascending = false,
    this.query = '',
    this.minValue,
    this.hideZero = false,
    this.hiddenSeries = const <int>{},
    this.limit,
    this.shape = RankChartShape.daftar,
  });

  /// Bawaan: jumlah terbesar dulu; mode persentase = persentase terendah dulu.
  factory RankOptions.defaults({bool sebagian = false}) => RankOptions(
    sortBy: sebagian ? RankSortBy.persen : RankSortBy.nilai,
    ascending: sebagian,
  );

  final RankSortBy sortBy;

  /// Indeks seri yang dipakai mengurutkan dan menjadi fokus.
  final int sortSeries;
  final bool ascending;

  /// Cari nama item.
  final String query;

  /// Nilai minimum seri fokus. Null = tanpa batas.
  final double? minValue;

  /// Sembunyikan item yang nilai utamanya nol.
  final bool hideZero;

  /// Indeks seri yang disembunyikan dari tampilan.
  final Set<int> hiddenSeries;

  /// Jumlah item grafik. Null = semua.
  final int? limit;
  final RankChartShape shape;

  int get activeFilterCount {
    int n = 0;
    if (query.trim().isNotEmpty) n++;
    if (minValue != null) n++;
    if (hideZero) n++;
    if (hiddenSeries.isNotEmpty) n++;
    if (limit != null) n++;
    return n;
  }

  /// Menghapus semua filter, urutan dan bentuk grafik tetap.
  RankOptions clearFilters() => RankOptions(
    sortBy: sortBy,
    sortSeries: sortSeries,
    ascending: ascending,
    shape: shape,
  );

  RankOptions copyWith({
    RankSortBy? sortBy,
    int? sortSeries,
    bool? ascending,
    String? query,
    double? minValue,
    bool clearMinValue = false,
    bool? hideZero,
    Set<int>? hiddenSeries,
    int? limit,
    bool clearLimit = false,
    RankChartShape? shape,
  }) {
    return RankOptions(
      sortBy: sortBy ?? this.sortBy,
      sortSeries: sortSeries ?? this.sortSeries,
      ascending: ascending ?? this.ascending,
      query: query ?? this.query,
      minValue: clearMinValue ? null : (minValue ?? this.minValue),
      hideZero: hideZero ?? this.hideZero,
      hiddenSeries: hiddenSeries ?? this.hiddenSeries,
      limit: clearLimit ? null : (limit ?? this.limit),
      shape: shape ?? this.shape,
    );
  }
}