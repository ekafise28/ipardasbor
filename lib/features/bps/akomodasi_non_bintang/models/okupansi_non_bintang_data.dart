import 'package:ipardasbor/shared/pagination/pagination_info.dart';
import 'package:ipardasbor/shared/utils/json_parse.dart';

/// Satu baris grafik batang: satu provinsi, satu nilai per tahun.
/// [values] sejajar dengan [OkupansiNonBintangChart.tahun];
/// null = tidak ada data provinsi itu pada tahun tersebut (bukan 0).
class OkupansiNonBintangBaris {
  const OkupansiNonBintangBaris({required this.provinsi, required this.values});

  final String provinsi;
  final List<double?> values;

  factory OkupansiNonBintangBaris.fromJson(Map<String, dynamic> j) =>
      OkupansiNonBintangBaris(
        provinsi: '${j['provinsi'] ?? '-'}',
        values: asList(j['values']).map(asDoubleOrNull).toList(),
      );
}

class OkupansiNonBintangChart {
  const OkupansiNonBintangChart({required this.tahun, required this.baris});

  /// Tahun yang dipakai, urut naik.
  final List<int> tahun;
  final List<OkupansiNonBintangBaris> baris;

  factory OkupansiNonBintangChart.fromJson(Map<String, dynamic> j) =>
      OkupansiNonBintangChart(
        tahun: asIntList(j['tahun']),
        baris: asMapList(
          j['baris'],
        ).map(OkupansiNonBintangBaris.fromJson).toList(),
      );
}

/// Satu baris rincian: provinsi + tahun + persentase.
class OkupansiNonBintangRow {
  const OkupansiNonBintangRow({
    required this.provinsi,
    required this.tahun,
    required this.persentase,
  });

  final String provinsi;
  final int tahun;
  final double persentase;

  /// Kunci unik baris (dipakai untuk ValueKey dan idOf).
  String get kunci => '$provinsi|$tahun';

  factory OkupansiNonBintangRow.fromJson(Map<String, dynamic> j) =>
      OkupansiNonBintangRow(
        provinsi: '${j['provinsi'] ?? '-'}',
        tahun: asInt(j['tahun']),
        persentase: asDouble(j['persentase']),
      );
}

class OkupansiNonBintangResult {
  const OkupansiNonBintangResult({
    required this.tahun,
    required this.provinsi,
    required this.chart,
    required this.items,
    required this.pagination,
  });

  /// Tahun yang benar-benar dipakai server (penting saat filter tahun kosong).
  final List<int> tahun;
  final List<String> provinsi;
  final OkupansiNonBintangChart chart;
  final List<OkupansiNonBintangRow> items;
  final PaginationInfo pagination;

  factory OkupansiNonBintangResult.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> meta = asMap(j['meta']);

    return OkupansiNonBintangResult(
      tahun: asIntList(meta['tahun']),
      provinsi: asStringList(meta['provinsi']),
      chart: OkupansiNonBintangChart.fromJson(asMap(j['chart'])),
      items: asMapList(
        j['items'],
      ).map(OkupansiNonBintangRow.fromJson).toList(),
      pagination: PaginationInfo.fromJson(asMap(j['pagination'])),
    );
  }
}