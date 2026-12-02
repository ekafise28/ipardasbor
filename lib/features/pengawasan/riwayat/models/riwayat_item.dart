/// Rincian status legalitas & OTA satu item riwayat.
class RiwayatIdentitas {
  const RiwayatIdentitas({
    required this.memilikiNib,
    required this.labelNib,
    required this.nib,
    required this.nku,
    required this.terdaftarOta,
  });

  final String? memilikiNib;
  final String? nku;
  final String labelNib;
  final String? nib;
  final String? terdaftarOta;

  factory RiwayatIdentitas.fromJson(Map<String, dynamic> json) {
    return RiwayatIdentitas(
      memilikiNib: json['memiliki_nib'] as String?,
      labelNib: (json['label_nib'] as String?) ?? '-',
      nib: json['nib'] as String?,
      nku: json['nku'] as String?,
      terdaftarOta: json['terdaftar_ota'] as String?,
    );
  }

  /// Contoh: "Tanpa NIB" atau "Tanpa NIB · Terdaftar OTA".
  String get ringkasan {
    final bool terdaftar = (terdaftarOta ?? '').toUpperCase() == 'YA';

    if (!terdaftar) {
      return labelNib;
    }

    return '$labelNib · Terdaftar OTA';
  }
}

/// Lokasi kabupaten & provinsi satu item riwayat.
class RiwayatLokasi {
  const RiwayatLokasi({required this.kabupaten, required this.provinsi});

  final String kabupaten;
  final String provinsi;

  factory RiwayatLokasi.fromJson(Map<String, dynamic> json) {
    return RiwayatLokasi(
      kabupaten: (json['kabupaten'] as String?) ?? '-',
      provinsi: (json['provinsi'] as String?) ?? '-',
    );
  }

  /// Contoh: "Kabupaten Sampang, Jawa Timur".
  String get gabungan {
    final List<String> bagian = <String>[
      kabupaten,
      provinsi,
    ].where((String value) => value.isNotEmpty && value != '-').toList();

    return bagian.isEmpty ? '-' : bagian.join(', ');
  }
}

/// Satu baris data pada daftar riwayat pengawasan.
class RiwayatItem {
  const RiwayatItem({
    required this.id,
    required this.jenis,
    required this.identitas,
    required this.namaUsaha,
    required this.lokasi,
    required this.petugas,
    required this.tanggal,
    required this.status,
    this.hasilValidasi,
    this.bidangUsaha,
  });

  final int id;
  final String jenis;
  final RiwayatIdentitas identitas;
  final String namaUsaha;
  final RiwayatLokasi lokasi;
  final String petugas;
  final DateTime? tanggal;
  final String status;
  final String? bidangUsaha;

  /// Hanya relevan untuk [jenis] == 'OSS'. Nilainya 'VALID' / 'TIDAK_VALID',
  /// atau null untuk data Non-OSS/OTA (tidak melalui tahap validasi ini).
  final String? hasilValidasi;

  bool get selesai => status.toUpperCase() == 'SELESAI';

  /// True kalau data OSS ini hasil validasinya TIDAK_VALID - dipakai untuk
  /// menampilkan badge peringatan di kartu/daftar riwayat.
  bool get ossTidakValid =>
      jenis.toUpperCase() == 'OSS' && hasilValidasi == 'TIDAK_VALID';

  factory RiwayatItem.fromJson(Map<String, dynamic> json) {
    return RiwayatItem(
      id: (json['id'] as num).toInt(),
      jenis: (json['jenis'] as String?) ?? '-',
      identitas: RiwayatIdentitas.fromJson(
        (json['identitas'] as Map<String, dynamic>?) ??
            const <String, dynamic>{},
      ),
      namaUsaha: (json['nama_usaha'] as String?) ?? '-',
      lokasi: RiwayatLokasi.fromJson(
        (json['lokasi'] as Map<String, dynamic>?) ?? const <String, dynamic>{},
      ),
      petugas: (json['petugas'] as String?) ?? '-',
      tanggal: json['tanggal'] != null
          ? DateTime.tryParse(json['tanggal'] as String)
          : null,
      status: (json['status'] as String?) ?? '-',
      hasilValidasi: json['hasil_validasi'] as String?,
      bidangUsaha: json['bidang_usaha'] as String?,
    );
  }
}
