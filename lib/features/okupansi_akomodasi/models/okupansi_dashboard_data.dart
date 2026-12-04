// Model data dashboard Okupansi. Bentuknya mengikuti JSON dari
// DashboardOkupansiController@data (isi kunci "data").

import 'package:ipardasbor/shared/utils/formatters.dart' show duaBelasDouble;
import 'package:ipardasbor/shared/utils/json_parse.dart';

class OkupansiSummary {
  const OkupansiSummary({
    required this.average,
    required this.latestAverage,
    required this.previousAverage,
    required this.changePoint,
    required this.growthYoy,
    required this.topProvince,
    required this.topValue,
    required this.peakMonth,
    required this.peakValue,
  });

  final double average;
  final double latestAverage;
  final double previousAverage;
  final double? changePoint;
  final double? growthYoy;
  final String? topProvince;
  final double topValue;

  /// 1-12, null = belum ada data.
  final int? peakMonth;
  final double peakValue;

  factory OkupansiSummary.fromJson(Map<String, dynamic> json) {
    return OkupansiSummary(
      average: asDouble(json['average']),
      latestAverage: asDouble(json['latest_average']),
      previousAverage: asDouble(json['previous_average']),
      changePoint: asDoubleOrNull(json['change_point']),
      growthYoy: asDoubleOrNull(json['growth_yoy']),
      topProvince: asStringOrNull(json['top_province']),
      topValue: asDouble(json['top_value']),
      peakMonth: asIntOrNull(json['peak_month']),
      peakValue: asDouble(json['peak_value']),
    );
  }
}

/// Satu baris label + nilai persen (tahunan, peringkat).
class OkupansiPoint {
  const OkupansiPoint({required this.label, required this.value});

  final String label;
  final double value;

  factory OkupansiPoint.fromJson(Map<String, dynamic> json) {
    return OkupansiPoint(
      label: asString(json['label'], '-'),
      value: asDouble(json['value']),
    );
  }
}

/// Satu garis grafik "Okupansi Bulanan" (provinsi + tahun).
class OkupansiSeries {
  const OkupansiSeries({
    required this.province,
    required this.year,
    required this.label,
    required this.months,
  });

  final String province;
  final String year;
  final String label;

  /// 12 nilai (Jan-Des); null = belum ada data bulan itu.
  final List<double?> months;

  factory OkupansiSeries.fromJson(Map<String, dynamic> json) {
    return OkupansiSeries(
      province: asString(json['province'], 'Provinsi'),
      year: asString(json['year']),
      label: asString(json['label'], '-'),
      months: duaBelasDouble(json['months'] ?? json['values']),
    );
  }
}

class OkupansiDashboardData {
  const OkupansiDashboardData({
    required this.summary,
    required this.updatedAt,
    required this.annual,
    required this.ranking,
    required this.bottom,
    required this.comparison,
  });

  final OkupansiSummary summary;
  final String updatedAt;
  final List<OkupansiPoint> annual;
  final List<OkupansiPoint> ranking;
  final List<OkupansiPoint> bottom;
  final List<OkupansiSeries> comparison;

  static List<OkupansiPoint> _points(dynamic v) =>
      asMapList(v).map(OkupansiPoint.fromJson).toList();

  factory OkupansiDashboardData.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> charts = asMap(json['charts']);

    return OkupansiDashboardData(
      summary: OkupansiSummary.fromJson(asMap(json['summary'])),
      updatedAt: asString(asMap(json['meta'])['updated_at'], '-'),
      annual: _points(charts['annual']),
      ranking: _points(charts['ranking']),
      bottom: _points(charts['bottom']),
      // Seri yang seluruh bulannya kosong dibuang (sama seperti web).
      comparison: asMapList(charts['province_comparison'])
          .map(OkupansiSeries.fromJson)
          .where((OkupansiSeries s) => s.months.any((double? v) => v != null))
          .toList(),
    );
  }
}
