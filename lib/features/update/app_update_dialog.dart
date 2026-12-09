import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:ipardasbor/features/update/app_update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

bool _sudahDicek = false;

/// Dipanggil dari Home. Sekali per pembukaan aplikasi, diam kalau gagal.
Future<void> cekPembaruanOtomatis(BuildContext context) async {
  if (kDebugMode || _sudahDicek) return;
  _sudahDicek = true;
  try {
    final AppUpdateInfo? info = await AppUpdateService.cek();
    if (info == null || !context.mounted) return;
    // Jangan menimpa halaman lain yang sudah dibuka pengguna.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    await _tampilkan(context, info);
  } on AppUpdateException {
    _sudahDicek = false;
  }
}

/// Dipanggil dari tombol di halaman Akun.
Future<void> cekPembaruanManual(BuildContext context) async {
  final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);
  void tulis(String teks) {
    pesan
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  tulis('Memeriksa pembaruan...');
  try {
    final AppUpdateInfo? info = await AppUpdateService.cek();
    if (info == null) {
      final PackageInfo paket = await PackageInfo.fromPlatform();
      tulis('Aplikasi sudah versi terbaru (${paket.version}).');
      return;
    }
    pesan.hideCurrentSnackBar();
    if (context.mounted) await _tampilkan(context, info);
  } on AppUpdateException catch (e) {
    tulis(e.message);
  }
}

Future<void> _tampilkan(BuildContext context, AppUpdateInfo info) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(info),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog(this.info);

  final AppUpdateInfo info;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _mengunduh = false;
  bool _batal = false;
  double? _progress;
  String? _galat;
  File? _apk;

  Future<void> _perbarui() async {
    setState(() {
      _galat = null;
      _batal = false;
    });
    try {
      File? apk = _apk;
      if (apk == null || !await apk.exists()) {
        setState(() {
          _mengunduh = true;
          _progress = null;
        });
        apk = await AppUpdateService.unduh(
          widget.info,
          dibatalkan: () => _batal || !mounted,
          onProgress: (double? p) {
            if (!mounted) return;
            // Perbarui layar hanya saat angka persen berubah.
            final int? baru = p == null ? null : (p * 100).floor();
            final int? lama = _progress == null
                ? null
                : (_progress! * 100).floor();
            if (baru != lama) setState(() => _progress = p);
          },
        );
        if (!mounted) return;
        setState(() {
          _apk = apk;
          _mengunduh = false;
        });
      }
      await AppUpdateService.pasang(apk);
    } on AppUpdateException catch (e) {
      if (!mounted) return;
      setState(() {
        _mengunduh = false;
        _galat = _batal ? null : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppUpdateInfo info = widget.info;
    final double? p = _progress;

    return PopScope(
      canPop: !_mengunduh,
      child: AlertDialog(
        title: Text('Pembaruan ${info.versionName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                info.notes.isEmpty ? 'Versi baru tersedia.' : info.notes,
              ),
              if (_mengunduh) ...<Widget>[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: p),
                const SizedBox(height: 6),
                Text(
                  p == null ? 'Mengunduh...' : 'Mengunduh ${(p * 100).floor()}%',
                ),
              ],
              if (_apk != null) ...<Widget>[
                const SizedBox(height: 12),
                const Text(
                  'Unduhan selesai. Jika diminta, izinkan pemasangan dari '
                  'aplikasi ini, lalu kembali dan tekan Pasang.',
                ),
              ],
              if (_galat != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _galat!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
        actions: _mengunduh
            ? <Widget>[
                TextButton(
                  onPressed: () => _batal = true,
                  child: const Text('Batal'),
                ),
              ]
            : <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Nanti'),
                ),
                FilledButton(
                  onPressed: _perbarui,
                  child: Text(_apk == null ? 'Perbarui' : 'Pasang'),
                ),
              ],
      ),
    );
  }
}
