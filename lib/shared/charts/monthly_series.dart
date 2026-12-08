import 'package:ipardasbor/shared/utils/formatters.dart' show duaBelasDouble;
import 'package:ipardasbor/shared/utils/json_parse.dart';

/// Satu deret grafik bulanan: nilai Jan-Des untuk satu provinsi (atau pintu,
/// atau INDONESIA) pada satu tahun. [values] selalu 12 elemen,
/// null = belum ada data bulan itu (garis putus, bukan 0).
///
/// Menggantikan deret lama di BPS, hotel, dan dashboard operasional.
class MonthlySeries {
  const MonthlySeries({
    required this.label,
    required this.provinsi,
    required this.tahun,
    required this.values,
    this.nasional = false,
    this.total = 0,
    this.rataRata = 0,
  });

  final String label;
  final String provinsi;
  final int tahun;
  final List<double?> values;
  final bool nasional;

  /// Jumlah setahun (wisatawan). 0 bila server tidak mengirimnya.
  final double total;

  /// Rata-rata setahun (okupansi). 0 bila server tidak mengirimnya.
  final double rataRata;

  /// Kunci unik deret (provinsi + tahun).
  String get kunci => '$provinsi|$tahun';

  /// Bentuk JSON deret provinsi/pintu. Nama kunci yang dikenal:
  /// provinsi|province, tahun|year, values|months|data.
  factory MonthlySeries.fromJson(Map<String, dynamic> j) => MonthlySeries(
    label: asString(j['label'], '-'),
    provinsi: asString(j['provinsi'] ?? j['province'], '-'),
    tahun: asInt(j['tahun'] ?? j['year']),
    values: duaBelasDouble(j['values'] ?? j['months'] ?? j['data']),
    nasional: j['nasional'] == true,
    total: asDouble(j['total']),
    rataRata: asDouble(j['rata_rata']),
  );

  /// Bentuk JSON `{tahun, data}` (satu garis per tahun, tanpa provinsi).
  factory MonthlySeries.tahunan(Map<String, dynamic> j) {
    final int tahun = asInt(j['tahun']);
    return MonthlySeries(
      label: '$tahun',
      provinsi: '',
      tahun: tahun,
      values: duaBelasDouble(j['data']),
    );
  }
}