import 'dart:math' as math show max;

import 'package:flutter/material.dart';

class BarSeries {
  final String name;
  final Color color;
  final List<double> values;

  /// false = nilai seri ini tidak boleh ditambahkan dengan seri lain.
  final bool bisaDijumlah;

  const BarSeries({
    required this.name,
    required this.color,
    required this.values,
    this.bisaDijumlah = true,
  });
}

extension JumlahSeri on List<BarSeries> {
  bool get bolehDijumlah => length <= 1 || every((s) => s.bisaDijumlah);

  /// Untuk urutan: total, atau seri pertama bila tidak boleh dijumlah.
  double nilaiUrut(List<double> v) =>
      bolehDijumlah ? v.fold<double>(0, (a, b) => a + b) : v.first;

  /// Untuk panjang batang: total, atau nilai terbesar.
  double nilaiSkala(List<double> v) =>
      bolehDijumlah ? v.fold<double>(0, (a, b) => a + b) : v.reduce(math.max);
}

class ChartSeriesData {
  final List<String> labels;
  final List<BarSeries> series;

  const ChartSeriesData({required this.labels, required this.series});

  static List<double> _numList(dynamic value) {
    if (value is! List) return <double>[];
    return value.map((e) {
      if (e is num) return e.toDouble();
      if (e == null) return 0.0;
      return double.tryParse(e.toString()) ?? 0.0;
    }).toList();
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return <String>[];
    return value.map((e) => e.toString()).toList();
  }

  factory ChartSeriesData.fromDynamic(
    dynamic json, {
    required List<MapEntry<String, Color>> seriesConfig,
    Map<String, String>? seriesLabelOverride,
    bool bisaDijumlah = true,
  }) {
    if (json is! Map) {
      return const ChartSeriesData(labels: [], series: []);
    }

    final labels = _stringList(json['labels']);

    final series = seriesConfig.map((entry) {
      return BarSeries(
        name: seriesLabelOverride?[entry.key] ?? entry.key,
        color: entry.value,
        values: _numList(json[entry.key]),
        bisaDijumlah: bisaDijumlah,
      );
    }).toList();

    return ChartSeriesData(labels: labels, series: series);
  }
}
