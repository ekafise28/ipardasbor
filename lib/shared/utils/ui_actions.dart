import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ipardasbor/app/app_theme.dart';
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

/// Membuka [url] di browser/aplikasi eksternal. Bila gagal, menampilkan
/// snackbar. Mengembalikan true bila berhasil dibuka.
///
/// Sengaja TIDAK memakai canLaunchUrl: di Android 11+ ia bisa bernilai
/// false (tanpa `<queries>` di manifest) padahal launchUrl berhasil.
Future<bool> bukaTautan(
  BuildContext context,
  String? url, {
  String pesanGagal = 'Tidak dapat membuka tautan.',
}) async {
  final String bersih = (url ?? '').trim();
  final Uri? uri = bersih.isEmpty ? null : Uri.tryParse(bersih);
  if (uri == null) {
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
