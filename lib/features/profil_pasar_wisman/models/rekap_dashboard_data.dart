// Model data dashboard Profil Pasar Wisman. Bentuknya mengikuti JSON dari
// DashboardWismanRekapController@data (isi kunci "data").

import 'package:ipardasbor/shared/utils/formatters.dart' show duaBelasInt;
import 'package:ipardasbor/shared/utils/json_parse.dart';

class RekapSummary {
  const RekapSummary({
    required this.total,
    required this.topNationality,
    required this.topNationalityTotal,
    required this.topPort,
    required this.topPortTotal,
  });

  final int total;
  final String? topNationality;
  final int topNationalityTotal;
  final String? topPort;
  final int topPortTotal;

  factory RekapSummary.fromJson(Map<String, dynamic> json) {
    return RekapSummary(
      total: asInt(json['total']),
      topNationality: asStringOrNull(json['top_nationality']),
      topNationalityTotal: asInt(json['top_nationality_total']),
      topPort: asStringOrNull(json['top_port']),
      topPortTotal: asInt(json['top_port_total']),
    );
  }
}

/// Satu baris label + jumlah (tahunan, peringkat, pangsa pasar).
class RekapPoint {
  const RekapPoint({required this.label, required this.total});

  final String label;
  final int total;

  factory RekapPoint.fromJson(Map<String, dynamic> json) {
    return RekapPoint(
      label: asString(json['label'], '-'),
      total: asInt(json['total']),
    );
  }
}

/// Satu garis "Perbandingan Bulanan Antar-Tahun".
class RekapMonthlySeries {
  const RekapMonthlySeries({required this.tahun, required this.data});

  final int tahun;

  /// 12 nilai (Jan-Des); null = belum ada data bulan itu.
  final List<int?> data;

  factory RekapMonthlySeries.fromJson(Map<String, dynamic> json) {
    return RekapMonthlySeries(
      tahun: asInt(json['tahun']),
      data: duaBelasInt(json['data']),
    );
  }
}

class RekapDashboardData {
  const RekapDashboardData({
    required this.summary,
    required this.updatedAt,
    required this.annual,
    required this.monthly,
    required this.nationalities,
    required this.marketShare,
    required this.ports,
  });

  final RekapSummary summary;
  final String updatedAt;
  final List<RekapPoint> annual;
  final List<RekapMonthlySeries> monthly;
  final List<RekapPoint> nationalities;
  final List<RekapPoint> marketShare;
  final List<RekapPoint> ports;

  static List<RekapPoint> _points(dynamic v) =>
      asMapList(v).map(RekapPoint.fromJson).toList();

  factory RekapDashboardData.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> charts = asMap(json['charts']);

    return RekapDashboardData(
      summary: RekapSummary.fromJson(asMap(json['summary'])),
      updatedAt: asString(asMap(json['meta'])['updated_at'], '-'),
      annual: _points(charts['annual']),
      monthly: asMapList(
        charts['monthly'],
      ).map(RekapMonthlySeries.fromJson).toList(),
      nationalities: _points(charts['nationalities']),
      marketShare: _points(charts['market_share']),
      ports: _points(charts['ports']),
    );
  }
}
