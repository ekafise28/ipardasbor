import 'package:flutter/material.dart';

import 'package:ipardasbor/app/app_theme.dart';
import '../../../core/cache/api_cache.dart';
import '../../../core/cache/cache_preferences.dart';
import '../../../core/cache/cache_status.dart';
import '../../../shared/utils/formatters.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/list_parts.dart';
import '../../home/models/menu_data.dart';
import '../../home/widgets/menu_list_tile.dart';

/// Pengaturan penyimpanan data offline (cache otomatis).
///
/// Data yang pernah dibuka dengan internet (dashboard, riwayat, daftar OSS,
/// Data Proyek, dsb) disimpan terenkripsi per akun dan bisa dilihat lagi saat
/// offline. Antrean pengajuan Non-OSS TIDAK termasuk di sini: antrean itu
/// tidak pernah dihapus oleh pengaturan ini.
class DataOfflinePage extends StatefulWidget {
  const DataOfflinePage({super.key});

  @override
  State<DataOfflinePage> createState() => _DataOfflinePageState();
}

class _DataOfflinePageState extends State<DataOfflinePage> {
  static const MenuData _menuSimpan = MenuData(
    title: 'Simpan data otomatis',
    description:
        'Dashboard, peta, data hotel, BPS, riwayat, profil, daftar OTA, '
        'daftar OSS, dan Data Proyek yang pernah dibuka tetap bisa dilihat '
        'tanpa internet (hanya baca). Disimpan terenkripsi per akun.',
    icon: Icons.cloud_download_outlined,
    color: AppTheme.menuSinkronisasi,
    backgroundColor: AppTheme.menuSinkronisasiBg,
  );
  static const MenuData _menuUkuran = MenuData(
    title: 'Batas ukuran per akun',
    description: '',
    icon: Icons.sd_storage_outlined,
    color: AppTheme.menuSinkronisasi,
    backgroundColor: AppTheme.menuSinkronisasiBg,
  );
  static const MenuData _menuHari = MenuData(
    title: 'Simpan data selama',
    description: 'Data yang lebih lama dihapus otomatis.',
    icon: Icons.history_rounded,
    color: AppTheme.menuSinkronisasi,
    backgroundColor: AppTheme.menuSinkronisasiBg,
  );

  final CachePreferences _pref = CachePreferences.instance;
  int _terpakai = 0;

  @override
  void initState() {
    super.initState();
    _muatUkuran();
  }

  Future<void> _muatUkuran() async {
    final int n = await ApiCache.instance.usageBytes();
    if (mounted) setState(() => _terpakai = n);
  }

  Future<bool> _konfirmasi(String judul, String isi, String aksi) {
    return showConfirmSheet(
      context,
      title: judul,
      message: Text(isi),
      confirmLabel: aksi,
    );
  }

  Future<void> _toggle(bool nyala) async {
    if (nyala) {
      await _pref.setEnabled(true);
      return;
    }
    final bool lanjut = await _konfirmasi(
      'Matikan penyimpanan otomatis?',
      'Data yang sudah tersimpan akan dihapus dari perangkat ini. Tanpa '
          'koneksi, dashboard, riwayat, dan daftar tidak bisa dibuka.',
      'Matikan',
    );
    if (!lanjut) return;
    await _pref.setEnabled(false);
    await ApiCache.instance.clearForCurrentUser();
    CacheStatus.instance.markLive();
    await _muatUkuran();
  }

  Future<void> _hapus() async {
    final bool lanjut = await _konfirmasi(
      'Hapus data tersimpan?',
      'Data tersimpan akun ini dihapus. Data akan tersimpan lagi saat Anda '
          'membuka halaman dengan koneksi internet.',
      'Hapus',
    );
    if (!lanjut) return;
    await ApiCache.instance.clearForCurrentUser();
    CacheStatus.instance.markLive();
    await _muatUkuran();
    if (!mounted) return;
    tampilkanPesan(context, 'Data tersimpan dihapus.', sukses: true);
  }

  Future<void> _pilihMb() async {
    final int? v = await showOptionSheet<int>(
      context,
      title: 'Batas ukuran per akun',
      selected: _pref.maxMb,
      opsi: <OpsiSheet<int>>[
        for (final int m in CachePreferences.pilihanMb)
          OpsiSheet<int>(value: m, label: '$m MB'),
      ],
    );
    if (v == null) return;
    await _pref.setMaxMb(v);
    await _muatUkuran();
  }

  Future<void> _pilihHari() async {
    final int? v = await showOptionSheet<int>(
      context,
      title: 'Simpan data selama',
      selected: _pref.maxDays,
      opsi: <OpsiSheet<int>>[
        for (final int h in CachePreferences.pilihanHari)
          OpsiSheet<int>(value: h, label: '$h hari'),
      ],
    );
    if (v != null) _pref.setMaxDays(v);
  }

  /// Nilai terpilih di ujung baris; tanda panah hanya bila baris aktif.
  Widget _nilai(String teks, bool aktif) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          teks,
          style: TextStyle(
            fontSize: AppTheme.fontIsi,
            color: AppTheme.textSecondary(context),
          ),
        ),
        if (aktif)
          const Icon(
            Icons.chevron_right_rounded,
            size: 22,
            color: AppTheme.textMuted,
          ),
      ],
    );
  }

  Widget _ringkasanPenyimpanan() {
    final int batas = _pref.maxBytes;
    final double rasio = batas == 0
        ? 0
        : (_terpakai / batas).clamp(0.0, 1.0).toDouble();
    final bool hampirPenuh = rasio >= 0.9;
    final Color warna = hampirPenuh ? AppTheme.warning : AppTheme.primaryColor;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                formatUkuranBytes(_terpakai),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor(context),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'dari ${_pref.maxMb} MB',
                  style: TextStyle(
                    fontSize: AppTheme.fontIsi,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: rasio,
              minHeight: 8,
              color: warna,
              backgroundColor: AppTheme.surfaceMuted(context),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hampirPenuh
                ? 'Hampir penuh. Data yang paling lama tidak dibuka akan '
                      'dihapus otomatis.'
                : 'Dipakai oleh data yang tersimpan untuk mode offline.',
            style: TextStyle(
              fontSize: AppTheme.fontIsiKecil,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Offline')),
      body: ListenableBuilder(
        listenable: _pref,
        builder: (BuildContext context, _) {
          final bool nyala = _pref.enabled;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            children: <Widget>[
              const SectionLabel('Penyimpanan'),
              InsetGroup(children: <Widget>[_ringkasanPenyimpanan()]),
              const SectionLabel('Penyimpanan otomatis'),
              InsetGroup(
                indent: InsetGroup.indentIkon,
                children: <Widget>[
                  MenuListTile(
                    menu: _menuSimpan,
                    maxBarisKeterangan: 6,
                    trailing: Switch.adaptive(value: nyala, onChanged: _toggle),
                  ),
                  MenuListTile(
                    menu: _menuUkuran,
                    onTap: nyala ? _pilihMb : null,
                    trailing: _nilai('${_pref.maxMb} MB', nyala),
                  ),
                  MenuListTile(
                    menu: _menuHari,
                    onTap: nyala ? _pilihHari : null,
                    trailing: _nilai('${_pref.maxDays} hari', nyala),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              InsetGroup(
                children: <Widget>[
                  InsetActionRow(
                    label: 'Hapus data tersimpan',
                    destruktif: true,
                    onTap: _terpakai > 0 ? _hapus : null,
                  ),
                ],
              ),
              const SectionLabel(
                'Data tetap tersimpan saat Anda keluar dari akun, dan hanya '
                'bisa dibuka oleh akun ini. Pengajuan Non-OSS yang belum '
                'terkirim tidak ikut terhapus.',
                footer: true,
              ),
            ],
          );
        },
      ),
    );
  }
}
