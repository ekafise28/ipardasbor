import 'dart:math' as math;

import 'package:ipardasbor/shared/utils/json_parse.dart';

// ======================================================================
// Angka
// ======================================================================

/// Memformat bilangan bulat dengan pemisah ribuan titik.
/// Contoh: 1234567 -> "1.234.567".
String formatNumber(int value) {
  final bool negative = value < 0;
  final String source = value.abs().toString();
  final StringBuffer result = StringBuffer(negative ? '-' : '');

  for (int index = 0; index < source.length; index++) {
    final int remaining = source.length - index;

    result.write(source[index]);

    if (remaining > 1 && remaining % 3 == 1) {
      result.write('.');
    }
  }

  return result.toString();
}

/// 1234567 -> "1,2 jt", 85000 -> "85 rb". Untuk label sumbu yang sempit.
String formatRingkas(double v) {
  String rapikan(double x) {
    final String s = x.toStringAsFixed(1);
    return s.endsWith('.0')
        ? s.substring(0, s.length - 2)
        : s.replaceFirst('.', ',');
  }

  if (v >= 1000000) return '${rapikan(v / 1000000)} jt';
  if (v >= 1000) return '${rapikan(v / 1000)} rb';
  return v.round().toString();
}

/// Jarak garis sumbu Y yang "bulat" (1, 2, 5 x 10^n), sekitar 4 garis.
double niceInterval(double max) {
  if (max <= 0) return 1;
  final double raw = max / 4;
  final double magnitude = math
      .pow(10, (math.log(raw) / math.ln10).floor())
      .toDouble();
  final double normalized = raw / magnitude;
  final double nice = normalized <= 1
      ? 1
      : normalized <= 2
      ? 2
      : normalized <= 5
      ? 5
      : 10;
  return nice * magnitude;
}

/// Daftar tepat 12 elemen (Jan-Des) dari JSON. Elemen yang kosong, tidak
/// valid, atau tidak ada menjadi null.
List<double?> duaBelasDouble(dynamic v) {
  final List<dynamic> src = v is List ? v : const <dynamic>[];
  return List<double?>.generate(
    12,
    (int i) => i < src.length ? asDoubleOrNull(src[i]) : null,
  );
}

/// Sama seperti [duaBelasDouble], untuk bilangan bulat (mis. jumlah wisatawan).
List<int?> duaBelasInt(dynamic v) {
  final List<dynamic> src = v is List ? v : const <dynamic>[];
  return List<int?>.generate(
    12,
    (int i) => i < src.length ? asIntOrNull(src[i]) : null,
  );
}

/// Persentase: 55.2 -> "55,20%" (default 2 desimal); null -> [kosong] ("—").
String formatPersen(double? v, {int desimal = 2, String kosong = '—'}) {
  if (v == null) return kosong;
  return '${v.toStringAsFixed(desimal).replaceFirst('.', ',')}%';
}

/// Pertumbuhan dengan tanda: 2.5 -> "+2,5%", -1.25 -> "-1,25%", null -> "N/A".
String formatPertumbuhan(double? v) {
  if (v == null) return 'N/A';
  String s = v.toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return '${v > 0 ? '+' : ''}${s.replaceFirst('.', ',')}%';
}

/// Ukuran berkas: "512 B", "48 KB", "1,5 MB".
String formatUkuranBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// "350 m", "2,4 km", "12 km".
String formatJarak(double km) {
  if (km < 1) return '${(km * 1000).round()} m';
  if (km < 10) return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  return '${km.round()} km';
}

// ======================================================================
// Tautan
// ======================================================================

/// Menambah https:// bila belum ada skema. Null/kosong menghasilkan null.
String? normalisasiUrl(String? url) {
  final String bersih = (url ?? '').trim();
  if (bersih.isEmpty) return null;
  if (bersih.startsWith('http://') || bersih.startsWith('https://')) {
    return bersih;
  }
  return 'https://$bersih';
}

/// Tautan Google Maps dari lat/lng. Menerima String maupun angka.
/// Null bila salah satunya kosong.
String? mapsUrl(Object? lat, Object? lng) {
  final double? a = double.tryParse('${lat ?? ''}'.trim());
  final double? b = double.tryParse('${lng ?? ''}'.trim());
  if (a == null || b == null || !a.isFinite || !b.isFinite) return null;
  if (a.abs() > 90 || b.abs() > 180) return null;
  return 'https://www.google.com/maps?q=$a,$b';
}

// ======================================================================
// Nomor telepon
// ======================================================================

/// Jenis nomor hasil [klasifikasiNomor].
enum JenisNomor {
  /// Seluler Indonesia (08... / 628...): bisa WhatsApp dan telepon.
  seluler,

  /// Telepon tetap atau nomor layanan (kode area, 1500..., 0800...).
  telepon,

  /// Bukan nomor yang masuk akal: tampil sebagai teks biasa.
  bukanNomor,
}

/// Hasil klasifikasi satu nomor beserta tautan aksinya.
class NomorTelepon {
  const NomorTelepon._(this.jenis, this.waUrl, this.telUrl);

  static const NomorTelepon bukanNomor = NomorTelepon._(
    JenisNomor.bukanNomor,
    null,
    null,
  );

  final JenisNomor jenis;

  /// "https://wa.me/628123..." - hanya untuk [JenisNomor.seluler].
  final String? waUrl;

  /// "tel:08123..." - null untuk [JenisNomor.bukanNomor].
  final String? telUrl;
}

/// Mengklasifikasikan nomor telepon.
///
/// Spasi, strip, titik, dan kurung dibuang dulu; awalan "+" dikenali.
///
/// - `08...` / `628...` (10-14 digit)      -> seluler (WhatsApp + telepon)
/// - `8...` tanpa nol (9-12 digit)         -> dianggap seluler
/// - `0...` selain 08, `62...` selain 628 -> telepon tetap (kode area)
/// - `1500...`, `0800...`, dsb (7-15 digit)-> telepon
/// - berisi huruf/simbol, terlalu pendek/panjang, atau semua digit sama
///                                         -> bukan nomor (tanpa aksi)
NomorTelepon klasifikasiNomor(String? raw) {
  final String teks = (raw ?? '').trim();
  if (teks.isEmpty) return NomorTelepon.bukanNomor;

  final bool pakaiPlus = teks.startsWith('+');
  final String d = teks
      .replaceAll(RegExp(r'[\s\-.()]'), '')
      .replaceFirst(RegExp(r'^\+'), '');

  if (!RegExp(r'^\d+$').hasMatch(d)) return NomorTelepon.bukanNomor;
  if (RegExp(r'^(\d)\1*$').hasMatch(d)) return NomorTelepon.bukanNomor;

  // Bentuk nasional (awalan 0).
  final String n;
  if (d.startsWith('62')) {
    n = '0${d.substring(2)}';
  } else if (!pakaiPlus &&
      d.startsWith('8') &&
      d.length >= 9 &&
      d.length <= 12) {
    n = '0$d'; // nol di depan hilang (mis. karena Excel).
  } else {
    n = d;
  }

  // 0800 adalah nomor layanan bebas pulsa, bukan seluler.
  if (n.startsWith('08') &&
      !n.startsWith('0800') &&
      n.length >= 10 &&
      n.length <= 14) {
    return NomorTelepon._(
      JenisNomor.seluler,
      'https://wa.me/62${n.substring(1)}',
      'tel:$n',
    );
  }

  // Minimal 7 digit supaya nomor layanan seperti "1500123" tetap dikenali.
  if (n.length >= 7 && n.length <= 15) {
    final bool asing = pakaiPlus && !d.startsWith('62');
    return NomorTelepon._(
      JenisNomor.telepon,
      null,
      asing ? 'tel:+$d' : 'tel:$n',
    );
  }

  return NomorTelepon.bukanNomor;
}

// ======================================================================
// Tanggal dan waktu
// ======================================================================

/// Satu-satunya daftar nama bulan di aplikasi.
const List<String> namaBulan = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// "Jan", "Feb", ... "Des": tiga huruf pertama [namaBulan], jadi tidak
/// perlu daftar kedua. Dipakai dengan indeks (bulan - 1), sama seperti
/// [namaBulan].
final List<String> bulanSingkat = <String>[
  for (final String b in namaBulan) b.substring(0, 3),
];

String _dua(int n) => n.toString().padLeft(2, '0');

/// "5 Mar 2026". Null bila [d] null.
String? formatTanggal(DateTime? d) {
  if (d == null) return null;
  return '${d.day} ${bulanSingkat[d.month - 1]} ${d.year}';
}

/// "5 Mar 2026, 09:05". Null bila [d] null.
String? formatTanggalJam(DateTime? d) {
  if (d == null) return null;
  return '${formatTanggal(d)}, ${_dua(d.hour)}:${_dua(d.minute)}';
}

/// "20 Okt 2026 08.00" (hari 2 digit, titik pemisah jam).
String formatWaktu(DateTime t) =>
    '${_dua(t.day)} ${bulanSingkat[t.month - 1]} ${t.year} '
    '${_dua(t.hour)}.${_dua(t.minute)}';

/// "05/03/2026".
String formatTanggalAngka(DateTime d) =>
    '${_dua(d.day)}/${_dua(d.month)}/${d.year}';

/// Rentang tanggal untuk chip/label filter: "05/03/2026 – 20/03/2026",
/// "Mulai 05/03/2026", atau "Sampai 20/03/2026". Kosong bila keduanya null.
String formatRentangTanggal(DateTime? mulai, DateTime? selesai) {
  if (mulai != null && selesai != null) {
    return '${formatTanggalAngka(mulai)} – ${formatTanggalAngka(selesai)}';
  }
  if (mulai != null) return 'Mulai ${formatTanggalAngka(mulai)}';
  if (selesai != null) return 'Sampai ${formatTanggalAngka(selesai)}';
  return '';
}

/// "2026-03-05": format yang diterima API Laravel.
String formatTanggalApi(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_dua(d.month)}-${_dua(d.day)}';

String? formatTanggalApiOrNull(DateTime? d) =>
    d == null ? null : formatTanggalApi(d);
