import 'dart:async' show unawaited;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:ipardasbor/features/notifications/services/notification_local_service.dart';
import 'package:ipardasbor/features/update/app_update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Dipanggil dari Home. Sekali per pembukaan aplikasi, diam kalau gagal.
const bool _ujiDiDebug = false; // ubah ke false setelah selesai uji

bool _sudahDicek = false;

Future<void> cekPembaruanOtomatis(BuildContext context) async {
  if ((kDebugMode && !_ujiDiDebug) || _sudahDicek) return;
  _sudahDicek = true;
  try {
    final AppUpdateInfo? info = await AppUpdateService.cek();
    if (info == null || !context.mounted) return;
    if (ModalRoute.of(context)?.isCurrent != true) {
      _sudahDicek = false; // coba lagi saat Home dibuka berikutnya
      return;
    }
    await _tampilkan(context, info);
  } on AppUpdateException catch (e) {
    debugPrint('Cek update otomatis gagal: ${e.message}');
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
  UnduhProgress? _kemajuan;
  String? _galat;
  File? _apk;

  @override
  void initState() {
    super.initState();
    // Ketuk notifikasi "Unduhan selesai" langsung membuka pemasang.
    NotificationLocalService.instance.onUpdateTap = () {
      if (mounted && _apk != null) _perbarui();
    };
  }

  @override
  void dispose() {
    NotificationLocalService.instance
      ..onUpdateTap = null
      ..batalkanUpdate();
    super.dispose();
  }

  String _ringkasan(UnduhProgress p) {
    final String sudah = formatUkuran(p.diterima);
    final String kecepatan = p.kecepatan > 0
        ? ' • ${formatKecepatan(p.kecepatan)}'
        : '';
    if (p.total <= 0) return '$sudah$kecepatan';
    return '${(p.fraksi! * 100).floor()}% • '
        '$sudah dari ${formatUkuran(p.total)}$kecepatan';
  }

  Future<void> _perbarui() async {
    setState(() {
      _galat = null;
      _batal = false;
    });
    final NotificationLocalService notif = NotificationLocalService.instance;
    try {
      File? apk = _apk;
      if (apk == null || !await apk.exists()) {
        await notif.requestPermission();
        await notif.mulaiLayananUnduh(
          judul: 'Mengunduh pembaruan ${widget.info.versionName}',
        );
        if (!mounted) return;

        setState(() {
          _mengunduh = true;
          _kemajuan = null;
        });
        apk = await AppUpdateService.unduh(
          widget.info,
          dibatalkan: () => _batal || !mounted,
          onProgress: (UnduhProgress p) {
            if (!mounted) return;
            setState(() => _kemajuan = p);
            unawaited(
              notif.tampilkanProgresUpdate(
                judul: 'Mengunduh pembaruan ${widget.info.versionName}',
                isi: _ringkasan(p),
                persen: p.fraksi == null ? null : (p.fraksi! * 100).floor(),
              ),
            );
          },
        );
        if (!mounted) return;
        setState(() {
          _apk = apk;
          _mengunduh = false;
        });
        await notif.hentikanLayananUnduh();
        await notif.tampilkanUpdateSelesai(versi: widget.info.versionName);
      }
      await AppUpdateService.pasang(apk);
    } on AppUpdateException catch (e) {
      await notif.batalkanUpdate();
      if (!mounted) return;
      setState(() {
        _mengunduh = false;
        _galat = _batal ? null : e.message;
      });
    }
  }

  String _teksProgres(UnduhProgress? p) {
    if (p == null) return 'Mengunduh...';
    final String sudah = formatUkuran(p.diterima);
    if (p.total <= 0) return 'Mengunduh $sudah';
    return 'Mengunduh ${(p.fraksi! * 100).floor()}% • '
        '$sudah dari ${formatUkuran(p.total)}';
  }

  @override
  Widget build(BuildContext context) {
    final AppUpdateInfo info = widget.info;

    return PopScope(
      canPop: !_mengunduh,
      child: AlertDialog(
        title: Text('Pembaruan ${info.versionName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(info.notes.isEmpty ? 'Versi baru tersedia.' : info.notes),
              if (_mengunduh) ...<Widget>[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: _kemajuan?.fraksi),
                const SizedBox(height: 6),
                Text(_teksProgres(_kemajuan)),
                if (_kemajuan != null && _kemajuan!.kecepatan > 0)
                  Text(
                    formatKecepatan(_kemajuan!.kecepatan),
                    style: Theme.of(context).textTheme.bodySmall,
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
