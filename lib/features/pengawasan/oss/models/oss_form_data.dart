import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:ipardasbor/core/constants/ota_platform_constants.dart';
import 'package:ipardasbor/features/pengawasan/riwayat/models/riwayat_detail.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';

/// Data form lanjutan validasi OSS.
///
/// Struktur field mengikuti kolom `tbl_oss_pengawasan` (lihat model
/// Laravel OssPengawasan) ditambah field khusus tahap ketidaksesuaian yang
/// masih dari alur `OssValidasiLanjutan` - backend belum final, jadi
/// [toFields] ini sifatnya sementara untuk keperluan visual/debug saja.
class OssFormData {
  OssFormData({
    required this.nib,
    required this.kbli,
    required this.nku,
    required this.isValid,
    this.kbliDesc = '',
    this.baselineOtaId,
    this.bidang = 'akomodasi',
    this.dariDaftar = true,
  });

  final bool dariDaftar;

  final String bidang;

  // --- Dari tahap validasi (readonly di form lanjutan) ---
  final String nib;
  final String kbli;
  final String nku;
  final bool isValid;
  final String kbliDesc;

  /// ID baris tbl_oss_baseline_ota, kalau alur ini berasal dari verifikasi
  /// Baseline OTA. Backend saat ini belum memakainya (lihat TODO backend).
  final int? baselineOtaId;

  String namaPemilik = '';
  String namaBrand = '';

  /// Kalau [isValid], nilai ini otomatis sama dengan [kbli].
  /// Kalau tidak, user memilih dari dropdown kode KBLI akomodasi.
  String jenisProduk = '';

  int? provinsiId;
  int? kabupatenId;
  int? kecamatanId;
  int? kelurahanId;

  String alamat = '';
  String latitude = '';
  String longitude = '';

  String npwpd = '';
  String website = '';
  String noHp = '';
  String email = '';

  String terdaftarOta = 'TIDAK';

  /// Key = nama platform (mis. booking_com), value = daftar URL.
  final Map<String, List<String>> otaUrls = <String, List<String>>{};
  String otaLainnyaNama = '';

  /// Hanya relevan kalau ![isValid].
  final List<String> statusKetidaksesuaian = <String>[];
  String keteranganKetidaksesuaian = '';

  String catatanPetugas = '';
  DateTime tanggalPengawasan = DateTime.now();

  final List<XFile> photos = <XFile>[];

  /// Mode edit data server (Riwayat). null = bukan mode ini.
  int? riwayatId;

  /// updated_at saat detail dibuka, dikirim balik untuk deteksi konflik (409).
  String? versiServer;

  final List<({int id, String url})> fotoLama = <({int id, String url})>[];
  final List<int> fotoHapusIds = <int>[];

  Map<String, String> toFields() {
    final Map<String, String> fields = <String, String>{
      // --- WAJIB ditambahkan (belum ada di form Non-OSS) ---
      'nib': nib.trim(),
      'kbli': kbli.trim(),
      'nku': nku.trim(),
      'bidang_usaha': bidang,
      'sumber_data': dariDaftar ? 'OSS' : 'NON OSS',
      if (kbliDesc.trim().isNotEmpty) 'kbli_desc': kbliDesc.trim(),

      // --- Sama seperti Non-OSS ---
      'nama_pemilik': namaPemilik.trim(),
      'nama_brand': namaBrand.trim(),
      'jenis_produk': jenisProduk.trim(),
      'alamat': alamat.trim(),
      'latitude': latitude.trim(),
      'longitude': longitude.trim(),
      'no_hp': noHp.trim(),
      'terdaftar_ota': terdaftarOta.trim().toUpperCase(),
      'status_pengawasan': '0',
      'tanggal_pengawasan': formatTanggalApi(tanggalPengawasan),
    };

    _addOptionalInt(fields, 'provinsi_id', provinsiId);
    _addOptionalInt(fields, 'kabupaten_id', kabupatenId);
    _addOptionalInt(fields, 'kecamatan_id', kecamatanId);
    _addOptionalInt(fields, 'kelurahan_id', kelurahanId);

    _addOptional(fields, 'npwpd', npwpd);
    _addOptional(fields, 'website', website);
    _addOptional(fields, 'email', email);
    _addOptional(fields, 'catatan_petugas', catatanPetugas);
    _addOptionalInt(fields, 'baseline_ota_id', baselineOtaId);

    // --- Hanya kalau data hasil validasi TIDAK VALID ---
    if (!isValid) {
      for (int i = 0; i < statusKetidaksesuaian.length; i++) {
        fields['status_ketidaksesuaian[$i]'] = statusKetidaksesuaian[i];
      }
      _addOptional(
        fields,
        'keterangan_ketidaksesuaian',
        keteranganKetidaksesuaian,
      );
    }

    if (terdaftarOta.trim().toUpperCase() == 'YA') {
      _addOtaFields(fields); // logic sama persis seperti NonOssFormData
    }

    return fields;
  }

  /// Mengisi field yang boleh diubah dari detail Riwayat (mode edit).
  /// nib/kbli/nku/isValid sudah diisi lewat konstruktor.
  void isiDariRiwayat(RiwayatDetail d) {
    riwayatId = d.id;
    versiServer = d.updatedAt?.toUtc().toIso8601String();

    namaPemilik = d.namaPemilik ?? '';
    namaBrand = d.namaBrand ?? '';
    jenisProduk = d.jenisProduk ?? '';

    provinsiId = d.wilayah.provinsiId;
    kabupatenId = d.wilayah.kabupatenId;
    kecamatanId = d.wilayah.kecamatanId;
    kelurahanId = d.wilayah.kelurahanId;

    alamat = d.alamat ?? '';
    latitude = d.latitude?.toStringAsFixed(8) ?? '';
    longitude = d.longitude?.toStringAsFixed(8) ?? '';

    npwpd = d.npwpd ?? '';
    website = d.website ?? '';
    noHp = d.noHp ?? '';
    email = d.email ?? '';

    terdaftarOta = (d.terdaftarOta ?? 'TIDAK').toUpperCase();
    for (final RiwayatDetailOta o in d.ota) {
      final String url = (o.urlListing ?? '').trim();
      if (url.isEmpty) continue;

      final String key = o.platformKey ?? OtaPlatform.lainnya;
      otaUrls.putIfAbsent(key, () => <String>[]).add(url);

      if (key == OtaPlatform.lainnya && otaLainnyaNama.isEmpty) {
        otaLainnyaNama = o.namaPlatform ?? '';
      }
    }

    statusKetidaksesuaian
      ..clear()
      ..addAll(d.statusKetidaksesuaian);
    keteranganKetidaksesuaian = d.keteranganKetidaksesuaian ?? '';
    catatanPetugas = d.catatanPetugas ?? '';
    tanggalPengawasan = d.tanggalPengawasan ?? DateTime.now();

    for (final RiwayatDetailFoto f in d.foto) {
      if (f.urlTampil.isNotEmpty) fotoLama.add((id: f.id, url: f.urlTampil));
    }
  }

  /// Field untuk POST edit. Field terkunci tidak dikirim (server juga
  /// mengabaikannya). Field opsional yang dikosongkan memang tidak ada di
  /// toFields(), dan server menyimpannya sebagai null.
  Map<String, String> toUpdateFields() {
    final Map<String, String> fields = toFields();

    for (final String kunci in const <String>[
      'nib',
      'kbli',
      'nku',
      'kbli_desc',
      'bidang_usaha',
      'sumber_data',
      'jenis_produk',
      'status_pengawasan',
      'tanggal_pengawasan',
      'baseline_ota_id',
    ]) {
      fields.remove(kunci);
    }

    fields['updated_at'] = versiServer ?? '';
    for (int i = 0; i < fotoHapusIds.length; i++) {
      fields['hapus_foto_ids[$i]'] = fotoHapusIds[i].toString();
    }
    return fields;
  }

  void _addOtaFields(Map<String, String> fields) {
    final List<MapEntry<String, List<String>>> selected = otaUrls.entries
        .where(
          (e) =>
              e.key.trim().isNotEmpty &&
              e.value.any((url) => url.trim().isNotEmpty),
        )
        .toList(growable: false);

    for (int i = 0; i < selected.length; i++) {
      final MapEntry<String, List<String>> entry = selected[i];
      final List<String> urls = entry.value
          .map((u) => u.trim())
          .where((u) => u.isNotEmpty)
          .toList(growable: false);

      fields['platform_ota[$i]'] = entry.key.trim();
      for (int j = 0; j < urls.length; j++) {
        fields['ota_urls[${entry.key.trim()}][$j]'] = urls[j];
      }
    }

    if (selected.any((e) => e.key.trim() == 'lainnya')) {
      _addOptional(fields, 'ota_lainnya_nama', otaLainnyaNama);
    }
  }

  void _addOptional(Map<String, String> fields, String key, String value) {
    final String clean = value.trim();
    if (clean.isNotEmpty) fields[key] = clean;
  }

  void _addOptionalInt(Map<String, String> fields, String key, int? value) {
    if (value != null) fields[key] = value.toString();
  }

  String debugJson() {
    const JsonEncoder encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toFields());
  }
}
