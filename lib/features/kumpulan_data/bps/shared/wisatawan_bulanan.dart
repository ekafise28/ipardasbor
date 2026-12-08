import 'package:ipardasbor/shared/utils/formatters.dart' show bulanSingkat;
import 'package:ipardasbor/shared/utils/json_parse.dart';

/// Bulan terakhir yang punya data pada satu tahun (2026 -> 6 = baru Juni).
class WisatawanBulanTerakhir {
  const WisatawanBulanTerakhir({required this.tahun, required this.bulan});

  final int tahun;
  final int bulan;

  factory WisatawanBulanTerakhir.fromJson(Map<String, dynamic> j) =>
      WisatawanBulanTerakhir(
        tahun: asInt(j['tahun']),
        bulan: asInt(j['bulan']),
      );
}

/// "2026: Jan–Jun" untuk tahun yang datanya belum sampai Desember.
/// Null kalau semua tahun lengkap.
String? catatanBulanTerakhir(List<WisatawanBulanTerakhir> daftar) {
  final List<String> bagian = <String>[
    for (final WisatawanBulanTerakhir b in daftar)
      if (b.bulan >= 1 && b.bulan < 12)
        '${b.tahun}: Jan–${bulanSingkat[b.bulan - 1]}',
  ];
  return bagian.isEmpty ? null : bagian.join(' · ');
}
