import 'package:ipardasbor/features/hotel/okupansi_hotel/models/okupansi_hotel_data.dart'
    show OkupansiSeries;
import 'package:ipardasbor/shared/pagination/pagination_info.dart';
import 'package:ipardasbor/shared/utils/formatters.dart' show duaBelasDouble;
import 'package:ipardasbor/shared/utils/json_parse.dart';

/// Satu kartu rincian: satu provinsi pada satu tahun, 12 bulan.
/// [bulan] selalu 12 elemen, null = belum ada data bulan itu.
class OkupansiBintangRow {
  const OkupansiBintangRow({
    required this.provinsi,
    required this.tahun,
    required this.nasional,
    required this.bulan,
    required this.rataRata,
  });

  final String provinsi;
  final int tahun;
  final bool nasional;
  final List<double?> bulan;
  final double? rataRata;

  /// Kunci unik baris (dipakai untuk ValueKey dan idOf).
  String get kunci => '$provinsi|$tahun';

  factory OkupansiBintangRow.fromJson(Map<String, dynamic> j) =>
      OkupansiBintangRow(
        provinsi: '${j['provinsi'] ?? '-'}',
        tahun: asInt(j['tahun']),
        nasional: j['nasional'] == true,
        bulan: duaBelasDouble(j['bulan']),
        rataRata: asDoubleOrNull(j['rata_rata']),
      );
}

class OkupansiBintangResult {
  const OkupansiBintangResult({
    required this.tahun,
    required this.provinsi,
    required this.series,
    required this.seriesDipotong,
    required this.totalSeries,
    required this.items,
    required this.pagination,
  });

  /// Tahun yang benar-benar dipakai server (penting saat filter tahun kosong).
  final List<int> tahun;
  final List<String> provinsi;
  final List<OkupansiSeries> series;
  final bool seriesDipotong;

  /// Jumlah deret selain INDONESIA sebelum dipotong.
  final int totalSeries;
  final List<OkupansiBintangRow> items;
  final PaginationInfo pagination;

  factory OkupansiBintangResult.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> meta = asMap(j['meta']);
    final Map<String, dynamic> chart = asMap(j['chart']);

    return OkupansiBintangResult(
      tahun: asIntList(meta['tahun']),
      provinsi: asStringList(meta['provinsi']),
      series: asMapList(chart['series']).map(OkupansiSeries.fromJson).toList(),
      seriesDipotong: chart['series_dipotong'] == true,
      totalSeries: asInt(chart['total_series']),
      items: asMapList(j['items']).map(OkupansiBintangRow.fromJson).toList(),
      pagination: PaginationInfo.fromJson(asMap(j['pagination'])),
    );
  }
}