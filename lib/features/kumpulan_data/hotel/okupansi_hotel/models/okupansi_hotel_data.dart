import 'package:ipardasbor/shared/charts/widgets/line_chart.dart';
import 'package:ipardasbor/shared/pagination/paginated_list_controller.dart';
import 'package:ipardasbor/shared/utils/formatters.dart' show duaBelasDouble;
import 'package:ipardasbor/shared/utils/json_parse.dart';

/// Satu baris tabel pivot web: hotel + tahun + 12 bulan.
class OkupansiHotelRow {
  const OkupansiHotelRow({
    required this.hotelId,
    required this.namaHotel,
    required this.provinsi,
    required this.kabKota,
    required this.tahun,
    required this.bulan,
    required this.rataRata,
  });

  final int hotelId;
  final String namaHotel;
  final String provinsi;
  final String kabKota;
  final int tahun;
  final List<double?> bulan;
  final double? rataRata;

  factory OkupansiHotelRow.fromJson(Map<String, dynamic> j) => OkupansiHotelRow(
    hotelId: asInt(j['hotel_id']),
    namaHotel: '${j['nama_hotel'] ?? '-'}',
    provinsi: '${j['provinsi'] ?? '-'}',
    kabKota: '${j['kab_kota'] ?? '-'}',
    tahun: asInt(j['tahun']),
    bulan: duaBelasDouble(j['bulan']),
    rataRata: asDoubleOrNull(j['rata_rata']),
  );
}

class OkupansiHotelResult {
  const OkupansiHotelResult({
    required this.tahun,
    required this.provinsi,
    required this.rataRata,
    required this.jumlahHotel,
    required this.series,
    required this.seriesDipotong,
    required this.totalSeries,
    required this.items,
    required this.pagination,
  });

  /// Tahun yang benar-benar dipakai server (penting saat filter tahun kosong).
  final List<int> tahun;
  final List<String> provinsi;
  final double rataRata;
  final int jumlahHotel;
  final List<MonthlySeries> series;
  final bool seriesDipotong;
  final int totalSeries;
  final List<OkupansiHotelRow> items;
  final PaginationInfo pagination;

  factory OkupansiHotelResult.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> meta = asMap(j['meta']);
    final Map<String, dynamic> sum = asMap(j['summary']);
    final Map<String, dynamic> chart = asMap(j['chart']);

    return OkupansiHotelResult(
      tahun: asIntList(meta['tahun']),
      provinsi: asStringList(meta['provinsi']),
      rataRata: asDouble(sum['rata_rata']),
      jumlahHotel: asInt(sum['jumlah_hotel']),
      series: asMapList(chart['series']).map(MonthlySeries.fromJson).toList(),
      seriesDipotong: chart['series_dipotong'] == true,
      totalSeries: asInt(chart['total_series']),
      items: asMapList(j['items']).map(OkupansiHotelRow.fromJson).toList(),
      pagination: PaginationInfo.fromJson(asMap(j['pagination'])),
    );
  }
}
