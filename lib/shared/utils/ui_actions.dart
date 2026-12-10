import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart' show normalisasiUrl;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Menampilkan satu snackbar (yang lama otomatis diganti). Bentuk, warna
/// dasar, dan posisi melayang diatur oleh snackBarTheme di AppTheme.
///
/// [sukses] null  : warna standar tema.
/// [sukses] true  : hijau.
/// [sukses] false : oranye tua (galat/peringatan).
/// [durasi] null  : durasi bawaan snackbar (4 detik).
///
/// Satu-satunya pintu snackbar. Jangan panggil ScaffoldMessenger langsung
/// dari halaman.
void tampilkanPesan(
  BuildContext context,
  String pesan, {
  bool? sukses,
  Duration? durasi,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(pesan),
        duration: durasi ?? const Duration(seconds: 4),
        backgroundColor: sukses == null
            ? null
            : (sukses ? AppTheme.success : AppTheme.warningStrong),
      ),
    );
}

/// Menyalin [teks] ke clipboard, memberi getaran ringan, lalu menampilkan
/// snackbar singkat "[label] disalin.". Satu-satunya jalur salin di app,
/// supaya perilakunya sama di kartu daftar maupun halaman detail.
Future<void> salinKeClipboard(
  BuildContext context,
  String teks,
  String label,
) async {
  await Clipboard.setData(ClipboardData(text: teks));
  HapticFeedback.selectionClick();
  if (!context.mounted) return;

  tampilkanPesan(
    context,
    '$label disalin.',
    durasi: const Duration(seconds: 1),
  );
}

/// Skema yang boleh dibuka. Skema lain (intent:, file:, content:,
/// javascript:, dll) ditolak, karena tautan bisa berasal dari data server.
const Set<String> _skemaDiizinkan = <String>{
  'http',
  'https',
  'tel',
  'mailto',
  'geo',
};

/// Membuka [url] di browser/aplikasi eksternal. Bila gagal, menampilkan
/// snackbar. Mengembalikan true bila berhasil dibuka.
///
/// Tautan tanpa skema (mis. "www.contoh.com") dianggap https. Skema di luar
/// [_skemaDiizinkan] ditolak.
///
/// Sengaja TIDAK memakai canLaunchUrl: di Android 11+ ia bisa bernilai
/// false (tanpa `<queries>` di manifest) padahal launchUrl berhasil.
Future<bool> bukaTautan(
  BuildContext context,
  String? url, {
  String pesanGagal = 'Tidak dapat membuka tautan.',
}) async {
  final String bersih = (url ?? '').trim();
  Uri? uri = bersih.isEmpty ? null : Uri.tryParse(bersih);

  // Tanpa skema (mis. "www.contoh.com"): anggap https.
  if (uri != null && uri.scheme.isEmpty) {
    final String? lengkap = normalisasiUrl(bersih);
    uri = lengkap == null ? null : Uri.tryParse(lengkap);
  }

  if (uri == null || !_skemaDiizinkan.contains(uri.scheme.toLowerCase())) {
    tampilkanPesan(context, 'Tautan tidak valid.');
    return false;
  }

  bool berhasil;
  try {
    berhasil = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    berhasil = false;
  }

  if (!berhasil && context.mounted) tampilkanPesan(context, pesanGagal);
  return berhasil;
}

/// Satu baris CSV. Aturan kutipnya meniru fputcsv di web: field diberi kutip
/// bila mengandung pemisah, koma, kutip, spasi, tab, atau baris baru.
/// Nilai "-" (kosong di tampilan) diekspor kosong, dan nilai berawalan
/// = + - @ (juga tab dan carriage return) diberi tanda ' agar tidak dibaca
/// sebagai rumus Excel.
String barisCsv(List<String> kolom) {
  final RegExp perluKutip = RegExp(r'[;,"\s]');
  final RegExp awalRumus = RegExp(r'^[=+\-@\t\r]');

  final String baris = kolom
      .map((String v) {
        String s = v == '-' ? '' : v;
        if (awalRumus.hasMatch(s)) s = "'$s";
        if (perluKutip.hasMatch(s)) s = '"${s.replaceAll('"', '""')}"';
        return s;
      })
      .join(';');

  return '$baris\r\n';
}

/// Stempel waktu untuk nama file, mis. "20261023-101530".
String stempelFile([DateTime? waktu]) =>
    DateFormat('yyyyMMdd-HHmmss').format(waktu ?? DateTime.now());

/// Mengubah teks (mis. nama provinsi) menjadi bagian nama file: huruf kecil,
/// angka, dan tanda hubung. "DKI Jakarta" menjadi "dki-jakarta".
String slugFile(String teks) => teks
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// Menulis CSV (BOM + ";" seperti ekspor di web) ke folder sementara lalu
/// membuka lembar bagikan.
Future<void> bagikanCsv({
  required String namaFile,
  required List<List<String>> baris,
  String? subjek,
}) async {
  final StringBuffer csv = StringBuffer('\uFEFF');
  for (final List<String> b in baris) {
    csv.write(barisCsv(b));
  }

  final Directory dir = await getTemporaryDirectory();
  final File file = File('${dir.path}/$namaFile');
  await file.writeAsBytes(utf8.encode(csv.toString()), flush: true);

  await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
      subject: subjek,
    ),
  );
}