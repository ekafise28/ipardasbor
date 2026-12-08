// Model data dashboard Wisman. Bentuknya mengikuti JSON dari
// DashboardOperasionalWismanController@data (isi kunci "data").

import 'package:ipardasbor/shared/charts/monthly_series.dart';
import 'package:ipardasbor/shared/utils/formatters.dart' show duaBelasInt;
import 'package:ipardasbor/shared/utils/json_parse.dart';

class WismanSummary {
  const WismanSummary({
    required this.total,
    required this.ytd,
    required this.ytdYear,
    required this.ytdMonth,
    required this.topGate,
    required this.topGateTotal,
  });

  final int total;
  final int ytd;
  final int ytdYear;
  final int ytdMonth;
  final String? topGate;
  final int topGateTotal;

  factory WismanSummary.fromJson(Map<String, dynamic> json) {
    return WismanSummary(
      total: asInt(json['total']),
      ytd: asInt(json['ytd']),
      ytdYear: asInt(json['ytd_year']),
      ytdMonth: asInt(json['ytd_month']),
      topGate: asStringOrNull(json['top_gate']),
      topGateTotal: asInt(json['top_gate_total']),
    );
  }
}

class WismanRank {
  const WismanRank({required this.label, required this.total});

  final String label;
  final int total;

  factory WismanRank.fromJson(Map<String, dynamic> json) {
    return WismanRank(
      label: asString(json['label'], '-'),
      total: asInt(json['total']),
    );
  }
}

class WismanDashboardData {
  const WismanDashboardData({
    required this.summary,
    required this.updatedAt,
    required this.monthly,
    required this.gateLand,
    required this.gateSea,
    required this.gateAir,
    required this.topGates,
    required this.topProvinces,
  });

  final WismanSummary summary;
  final String updatedAt;
  final List<MonthlySeries> monthly;
  final List<MonthlySeries> gateLand;
  final List<MonthlySeries> gateSea;
  final List<MonthlySeries> gateAir;
  final List<WismanRank> topGates;
  final List<WismanRank> topProvinces;

  static List<MonthlySeries> _gate(dynamic v) =>
      asMapList(v).map(MonthlySeries.fromJson).toList();

  static List<WismanRank> _rank(dynamic v) =>
      asMapList(v).map(WismanRank.fromJson).toList();

  factory WismanDashboardData.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> charts = asMap(json['charts']);
    final Map<String, dynamic> gates = asMap(charts['gate_comparisons']);

    return WismanDashboardData(
      summary: WismanSummary.fromJson(asMap(json['summary'])),
      updatedAt: asString(asMap(json['meta'])['updated_at'], '-'),
      monthly: asMapList(charts['monthly']).map(MonthlySeries.tahunan).toList(),
      gateLand: _gate(gates['darat']),
      gateSea: _gate(gates['laut']),
      gateAir: _gate(gates['udara']),
      topGates: _rank(charts['top_gates']),
      topProvinces: _rank(charts['top_provinces']),
    );
  }
}
