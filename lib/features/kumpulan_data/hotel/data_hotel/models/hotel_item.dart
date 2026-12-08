import 'package:ipardasbor/shared/utils/json_parse.dart'
    show asInt, asStringOrNull;

/// Satu jenis karyawan: jumlah sebelumnya dan yang terdampak.
class HotelKaryawan {
  const HotelKaryawan(this.label, this.sebelumnya, this.terdampak);
  final String label;
  final int sebelumnya;
  final int terdampak;
}

/// Satu hotel. Field detail (alamat, PIC, dst) hanya terisi dari endpoint
/// detail; daftar tidak mengirimnya, jadi semuanya nullable.
class HotelItem {
  const HotelItem({
    required this.id,
    required this.namaHotel,
    required this.provinsi,
    required this.kabKota,
    required this.karyawan,
    this.statusHotel,
    this.kamar = 0,
    this.meetingMice = 0,
    this.pelayananDapur = 0,
    this.alamat,
    this.kondisiDanDampak,
    this.picEmail,
    this.picWhatsapp,
    this.alatTransportasi,
  });

  final int id;
  final String namaHotel;
  final String provinsi;
  final String kabKota;
  final String? statusHotel;
  final List<HotelKaryawan> karyawan; // Tetap, PKWT, PKWTT, DW, Casual
  final int kamar;
  final int meetingMice;
  final int pelayananDapur;
  final String? alamat;
  final String? kondisiDanDampak;
  final String? picEmail;
  final String? picWhatsapp;
  final String? alatTransportasi;

  int get totalKaryawan =>
      karyawan.fold(0, (int a, HotelKaryawan k) => a + k.sebelumnya);
  int get totalTerdampak =>
      karyawan.fold(0, (int a, HotelKaryawan k) => a + k.terdampak);

  static const Map<String, String> _jenis = <String, String>{
    'tetap': 'Tetap',
    'pkwt': 'PKWT',
    'pkwtt': 'PKWTT',
    'dw': 'DW',
    'casual': 'Casual',
  };

  factory HotelItem.fromJson(Map<String, dynamic> j) {
    return HotelItem(
      id: asInt(j['id']),
      namaHotel: asStringOrNull(j['nama_hotel']) ?? '-',
      provinsi: asStringOrNull(j['provinsi']) ?? '-',
      kabKota: asStringOrNull(j['kab_kota']) ?? '-',
      statusHotel: asStringOrNull(j['status_hotel']),
      karyawan: <HotelKaryawan>[
        for (final MapEntry<String, String> e in _jenis.entries)
          HotelKaryawan(
            e.value,
            asInt(j['total_karyawan_${e.key}_sebelumnya']),
            asInt(j['total_karyawan_${e.key}_terdampak']),
          ),
      ],
      kamar: asInt(j['kapasitas_total_kamar']),
      meetingMice: asInt(j['kapasitas_meeting_mice']),
      pelayananDapur: asInt(j['kapasitas_pelayanan_dapur']),
      alamat: asStringOrNull(j['alamat']),
      kondisiDanDampak: asStringOrNull(j['kondisi_dan_dampak']),
      picEmail: asStringOrNull(j['pic_email']),
      picWhatsapp: asStringOrNull(j['pic_whatsapp']),
      alatTransportasi: asStringOrNull(j['kapasitas_alat_transportasi']),
    );
  }
}
