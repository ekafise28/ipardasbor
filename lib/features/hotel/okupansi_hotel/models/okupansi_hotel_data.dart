import 'package:ipardasbor/shared/pagination/pagination_info.dart';
import 'package:ipardasbor/shared/utils/formatters.dart' show duaBelasDouble;
import 'package:ipardasbor/shared/utils/json_parse.dart';

/// Satu deret grafik: satu provinsi (atau INDONESIA) pada satu tahun.
/// [values] selalu 12 elemen, null = belum ada data bulan itu.
class OkupansiSeries {
  const OkupansiSeries({
    required this.label,
    required this.provinsi,
    required this.tahun,
    required this.values,
    required this.rataRata,
    required this.nasional,
  });

  final String label;
  final String provinsi;
  final int tahun;
  final List<double?> values;
  final double rataRata;
  final bool nasional;

  /// Kunci unik deret (provinsi + tahun), untuk menyembunyikan garis lewat legenda.
  String get kunci => '$provinsi|$tahun';

  factory OkupansiSeries.fromJson(Map<String, dynamic> j) => OkupansiSeries(
    label: '${j['label'] ?? ''}',
    provinsi: '${j['provinsi'] ?? ''}',
    tahun: asInt(j['tahun']),
    values: duaBelasDouble(j['values']),
    rataRata: asDouble(j['rata_rata']),
    nasional: j['nasional'] == true,
  );
}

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
  final List<OkupansiSeries> series;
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
      series: asMapList(chart['series']).map(OkupansiSeries.fromJson).toList(),
      seriesDipotong: chart['series_dipotong'] == true,
      totalSeries: asInt(chart['total_series']),
      items: asMapList(j['items']).map(OkupansiHotelRow.fromJson).toList(),
      pagination: PaginationInfo.fromJson(asMap(j['pagination'])),
    );
  }
}