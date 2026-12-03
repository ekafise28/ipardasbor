import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ipardasbor/core/constants/ota_platform_constants.dart';
import 'package:ipardasbor/features/pengawasan/oss/models/oss_jenis_produk_akomodasi.dart';
import 'package:ipardasbor/features/sinkronisasi/widgets/sync_table.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/utils/ota_utils.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart' show showConfirmSheet;
import 'package:ipardasbor/shared/widgets/form/status_ketidaksesuaian_selector.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/offline/non_oss_queue_store.dart';
import '../../pengawasan/non_oss/services/non_oss_service.dart';

import 'package:ipardasbor/app/app_theme.dart';
import '../../../shared/widgets/detail_cards.dart';

import '../../pengawasan/non_oss/offline/non_oss_local_data.dart';
import '../../pengawasan/non_oss/offline/offline_queue_service.dart';
import '../../pengawasan/non_oss/offline/sync_service.dart';
import '../../../shared/region/data/wilayah_local_database.dart';
import '../../pengawasan/non_oss/non_oss_form_page.dart';
import '../../pengawasan/non_oss/offline/draft_completeness.dart';

import '../../../core/constants/bidang_usaha_constants.dart';

/// Halaman detail satu ajuan Non-OSS yang berada di antrean lokal.
///
/// Menampilkan seluruh isi payload form, status sinkronisasi, dan
/// menyediakan aksi Sync satuan serta Hapus ajuan.
///
/// Mengembalikan nilai melalui Navigator.pop:
/// - 'synced'  : ajuan berhasil disinkronkan
/// - 'deleted' : ajuan dihapus dari antrean
/// - null      : tidak ada perubahan (kembali biasa)
class SubmissionDetailPage extends StatefulWidget {
  const SubmissionDetailPage({
    super.key,
    required this.data,
    required this.syncService,
    required this.queueService,
  });

  final NonOssLocalData data;
  final NonOssSyncService syncService;
  final OfflineQueueService queueService;

  @override
  State<SubmissionDetailPage> createState() => _SubmissionDetailPageState();
}

class _SubmissionDetailPageState extends State<SubmissionDetailPage> {
  late NonOssLocalData _data;
  bool _isSyncing = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _data = widget.data;
    _loadRegionNames();
    _muatLabelJenisProduk();
  }

  String? _labelJenisProdukTampil;

  Future<void> _muatLabelJenisProduk() async {
    final String? kode = _data.payload['jenis_produk'];
    if (kode == null || kode.trim().isEmpty) return;

    final String bidang = _data.payload['bidang_usaha'] ?? 'akomodasi';

    final List<MapEntry<String, String>> daftar = bidang == 'akomodasi'
        ? JenisProdukAkomodasi.options
        : await NonOssService.jenisProdukTersimpan(bidang);

    for (final e in daftar) {
      if (e.key == kode) {
        if (mounted) {
          setState(
            () => _labelJenisProdukTampil = e.value.startsWith(e.key)
                ? e.value
                : '${e.key} - ${e.value}',
          );
        }
        return;
      }
    }
  }

  Map<String, String> _regionNames = <String, String>{};

  Future<void> _loadRegionNames() async {
    final WilayahLocalDatabase db = WilayahLocalDatabase.instance;
    final Map<String, String> resolved = <String, String>{};

    final int? provinceId = int.tryParse(_data.payload['provinsi_id'] ?? '');
    final int? regencyId = int.tryParse(_data.payload['kabupaten_id'] ?? '');
    final int? districtId = int.tryParse(_data.payload['kecamatan_id'] ?? '');
    final int? villageId = int.tryParse(_data.payload['kelurahan_id'] ?? '');

    if (provinceId != null) {
      final String? name = await db.provinceName(provinceId);
      if (name != null) resolved['provinsi_id'] = name;
    }
    if (regencyId != null) {
      final String? name = await db.regencyName(regencyId);
      if (name != null) resolved['kabupaten_id'] = name;
    }
    if (districtId != null) {
      final String? name = await db.districtName(districtId);
      if (name != null) resolved['kecamatan_id'] = name;
    }
    if (villageId != null) {
      final String? name = await db.villageName(villageId);
      if (name != null) resolved['kelurahan_id'] = name;
    }

    if (mounted) setState(() => _regionNames = resolved);
  }

  List<Baris> _informasiUsahaRows() {
    final Map<String, String> p = _data.payload;
    return <Baris>[
      Baris(
        'Bidang Usaha',
        BidangUsahaOpsi.namaDari(p['bidang_usaha'] ?? 'akomodasi'),
      ),
      Baris('Nama Pemilik', p['nama_pemilik']),
      Baris('Nama Brand', p['nama_brand']),
      Baris('Jenis Produk', _labelJenisProdukTampil ?? p['jenis_produk']),
      Baris('Website', p['website'], url: normalisasiUrl(p['website'])),
      Baris.telepon('No. HP', p['no_hp']),
      Baris('Email', p['email']),
    ];
  }

  List<Baris> _legalitasRows() {
    final Map<String, String> p = _data.payload;
    return <Baris>[
      Baris('Memiliki NIB', p['memiliki_nib']),
      Baris('NPWPD', p['npwpd']),
      Baris('Terdaftar OTA', p['terdaftar_ota']),
    ];
  }

  List<Baris> _lokasiRows() {
    final Map<String, String> p = _data.payload;
    return <Baris>[
      Baris('Provinsi', _regionNames['provinsi_id']),
      Baris('Kabupaten/Kota', _regionNames['kabupaten_id']),
      Baris('Kecamatan', _regionNames['kecamatan_id']),
      Baris('Kelurahan', _regionNames['kelurahan_id']),
      Baris('Alamat', p['alamat'], salin: true),
      Baris.koordinat(p['latitude'], p['longitude']),
    ];
  }

  /// Gabungan semua status_ketidaksesuaian[i] dari payload, urut indeks.
  List<String> _statusKetidaksesuaianList() {
    final RegExp pola = RegExp(r'^status_ketidaksesuaian\[(\d+)\]$');
    final Map<int, String> byIndex = <int, String>{};

    for (final MapEntry<String, String> e in _data.payload.entries) {
      final Match? m = pola.firstMatch(e.key);
      if (m != null && e.value.trim().isNotEmpty) {
        byIndex[int.parse(m.group(1)!)] = e.value.trim();
      }
    }

    // Data "Tidak" selalu bernilai tetap, walau draft lama belum menyimpannya.
    if (byIndex.isEmpty &&
        (_data.payload['memiliki_nib'] ?? '').toUpperCase() == 'TIDAK') {
      return <String>[
        StatusKetidaksesuaianSelector.labelDari('NIB_TIDAK_DITEMUKAN'),
      ];
    }
    if (byIndex.isEmpty) return const <String>[];

    final List<int> urut = byIndex.keys.toList()..sort();
    return urut
        .map((int i) => StatusKetidaksesuaianSelector.labelDari(byIndex[i]!))
        .toList();
  }

  List<Baris> _hasilPengawasanRows() {
    final Map<String, String> p = _data.payload;
    return <Baris>[
      Baris.chips('Status Pengawasan', _statusKetidaksesuaianList()),
      Baris('Keterangan', p['keterangan']),
      Baris('Catatan Petugas', p['catatan_petugas']),
      Baris('Tanggal Pengawasan', p['tanggal_pengawasan']),
    ];
  }

  Future<void> _sync() async {
    if (_isSyncing || _isDeleting || _data.isDraft) return;

    setState(() => _isSyncing = true);

    bool success = false;
    try {
      success = await widget.syncService
          .syncOne(_data)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      success = false;
    } catch (_) {
      success = false;
    }

    // Ambil ulang data dari database: syncOne() sudah mengubah
    // last_attempt_at (dan retry_count kalau gagal) lewat markSyncing /
    // markFailed. Tanpa refetch ini, angka di layar tetap versi lama
    // karena _data cuma snapshot saat halaman pertama dibuka.
    if (mounted) {
      final NonOssLocalData? refreshed = await NonOssQueueStore.instance
          .getByClientUuid(_data.clientUuid);
      if (refreshed != null) {
        setState(() => _data = refreshed);
      }
    }

    if (mounted) setState(() => _isSyncing = false);
    if (!mounted) return;

    if (success) {
      tampilkanPesan(context, 'Ajuan berhasil disinkronkan.', sukses: true);
      Navigator.of(context).pop('synced');
    } else {
      tampilkanPesan(
        context,
        'Sinkronisasi gagal. Periksa internet atau server lalu coba lagi.',
        sukses: false,
      );
    }
  }

  Future<void> _openEdit() async {
    final Object? result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => NonOssFormPage(editingData: _data),
      ),
    );

    if (result == true && mounted) {
      Navigator.of(context).pop('edited');
    }
  }

  Future<void> _confirmDelete() async {
    if (_isSyncing || _isDeleting) return;

    final bool confirmed = await showConfirmSheet(
      context,
      title: 'Hapus ajuan ini?',
      message: Text(
        'Data "${_data.displayName}" akan dihapus permanen dari perangkat '
        'ini beserta foto yang tersimpan. Tindakan ini tidak dapat '
        'dibatalkan.',
      ),
      confirmLabel: 'Hapus',
    );
    if (!confirmed) return;

    setState(() => _isDeleting = true);

    bool success = false;
    try {
      await widget.queueService.delete(_data);
      success = true;
    } catch (_) {
      success = false;
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }

    if (!mounted) return;

    if (success) {
      tampilkanPesan(context, 'Ajuan berhasil dihapus.', sukses: true);
      Navigator.of(context).pop('deleted');
    } else {
      tampilkanPesan(
        context,
        'Gagal menghapus ajuan. Silakan coba lagi.',
        sukses: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool failed = _data.isFailed;
    final bool isDraft = _data.isDraft;
    final Color statusColor = submissionStatus(_data).color;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColorDynamic(context),
      appBar: AppBar(
        title: const Text('Detail Ajuan'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit',
            onPressed: _isSyncing || _isDeleting ? null : _openEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          children: [
            StatusHeaderCard(
              jenis: StatusBadge(text: 'NON OSS', color: AppTheme.menuNonOss),
              title: _data.displayName,
              subtitle: 'Dibuat ${formatTanggalJam(_data.createdAt.toLocal())}',
              errorMessage: (!isDraft && failed) ? _data.lastError : null,
              badges: <StatusBadge>[
                StatusBadge(
                  text: isDraft
                      ? 'Draft'
                      : (failed ? 'Gagal Sync' : 'Menunggu Sync'),
                  color: statusColor,
                  titik: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isDraft) ...[
              _DraftChecklistCard(data: _data),
              const SizedBox(height: 12),
            ],
            if (_data.photoPaths.isNotEmpty) ...[
              FotoGallerySection(
                foto: <FotoItem>[
                  for (final String path in _data.photoPaths)
                    FotoItem.file(path),
                ],
              ),
              const SizedBox(height: 12),
            ],
            SectionCard(
              icon: Icons.storefront_outlined,
              title: 'Informasi Usaha',
              rows: _informasiUsahaRows(),
            ),
            const SizedBox(height: 12),
            SectionCard(
              icon: Icons.verified_outlined,
              title: 'Legalitas',
              rows: _legalitasRows(),
            ),
            const SizedBox(height: 12),
            SectionCard(
              icon: Icons.place_outlined,
              title: 'Lokasi',
              rows: _lokasiRows(),
            ),
            const SizedBox(height: 12),
            SectionCard(
              icon: Icons.fact_check_outlined,
              title: 'Hasil Pengawasan',
              rows: _hasilPengawasanRows(),
            ),
            const SizedBox(height: 12),
            OtaListSection(title: 'Platform OTA', items: _parseOtaEntries()),
          ],
        ),
      ),

      // Aksi menempel di bawah layar, selalu terlihat tanpa menggulir.
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          border: Border(
            top: BorderSide(color: AppTheme.border(context), width: 0.5),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: _buildActionButtons(context, failed, isDraft),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, bool failed, bool isDraft) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isDeleting || _isSyncing ? null : _confirmDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.danger,
              side: BorderSide(color: AppTheme.danger.withValues(alpha: 0.5)),
            ),
            icon: _isDeleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline_rounded, size: 19),
            label: Text(_isDeleting ? 'Menghapus...' : 'Hapus'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: _isSyncing || _isDeleting
                ? null
                : (isDraft ? _openEdit : _sync),
            style: isDraft
                ? FilledButton.styleFrom(
                    backgroundColor: submissionStatus(_data).color,
                  )
                : null,
            icon: _isSyncing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    isDraft ? Icons.edit_note_rounded : Icons.sync_rounded,
                    size: 19,
                  ),
            label: Text(
              _isSyncing
                  ? 'Menyinkronkan...'
                  : (isDraft
                        ? 'Lanjutkan Isi'
                        : (failed ? 'Coba Sync Lagi' : 'Sync Sekarang')),
            ),
          ),
        ),
      ],
    );
  }

  /// Platform OTA yang diisi di form, satu per platform beserta URL-nya.
  /// Ajuan lokal tidak punya status/harga/rating (itu diisi lewat proses
  /// verifikasi OSS), jadi hanya nama platform dan tautan yang tampil.
  List<OtaListingItem> _parseOtaEntries() {
    final Map<String, String> payload = _data.payload;
    final String lainnyaNama = payload['ota_lainnya_nama'] ?? '';

    return OtaFields.parse(payload).entries
        .map(
          (MapEntry<String, List<String>> e) => OtaListingItem(
            judul: OtaPlatform.labelTampil(e.key, lainnyaNama: lainnyaNama),
            urls: e.value,
          ),
        )
        .toList();
  }
}

/// Ikon tiap bagian formulir, mengikuti urutan dari
/// [DraftCompletenessChecker.checkModules].
const List<IconData> _ikonDraftBagian = <IconData>[
  Icons.store_outlined,
  Icons.location_city_outlined,
  Icons.gps_fixed_rounded,
  Icons.contact_phone_outlined,
  Icons.travel_explore_rounded,
  Icons.fact_check_outlined,
  Icons.photo_camera_outlined,
];

/// Ringkasan kelengkapan draft pada halaman Detail Ajuan.
/// Menggunakan pemeriksaan modul yang sama dengan SyncDraftCard.
class _DraftChecklistCard extends StatelessWidget {
  const _DraftChecklistCard({required this.data});

  final NonOssLocalData data;

  @override
  Widget build(BuildContext context) {
    final List<DraftModule> modules = DraftCompletenessChecker.checkModules(
      data.payload,
      data.photoPaths,
    );
    final int total = modules.length;
    final int lengkap = modules.where((DraftModule m) => m.isComplete).length;
    final int tertunda = total - lengkap;
    final int persen = total == 0 ? 0 : ((lengkap / total) * 100).round();
    final bool semuaLengkap = total > 0 && lengkap == total;
    final Color progressColor = semuaLengkap
        ? AppTheme.success
        : AppTheme.primaryColor;

    return DetailCard(
      icon: Icons.checklist_rounded,
      title: 'Data Yang Belum Lengkap',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Progres Kelengkapan Formulir',
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontSize: AppTheme.fontIsiKecil,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$persen%',
                style: TextStyle(
                  color: progressColor,
                  fontSize: AppTheme.fontIsi,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : lengkap / total,
              minHeight: 7,
              color: progressColor,
              backgroundColor: AppTheme.border(context),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '$lengkap dari $total bagian lengkap',
                  style: TextStyle(
                    color: AppTheme.textSecondary(context),
                    fontSize: AppTheme.fontKeterangan,
                  ),
                ),
              ),
              Text(
                '$tertunda bagian tertunda',
                style: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: AppTheme.fontKeterangan,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'RINCIAN BAGIAN FORMULIR',
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: AppTheme.fontKeterangan,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < modules.length; i++)
            _DraftModuleRow(
              nomor: i + 1,
              module: modules[i],
              icon: i < _ikonDraftBagian.length
                  ? _ikonDraftBagian[i]
                  : Icons.circle_outlined,
            ),
          if (semuaLengkap) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Semua bagian sudah lengkap. Tekan "Lanjutkan Isi" untuk '
              'meninjau kembali sebelum data dikirim.',
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontKeterangan,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DraftModuleRow extends StatelessWidget {
  const _DraftModuleRow({
    required this.nomor,
    required this.module,
    required this.icon,
  });

  final int nomor;
  final DraftModule module;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final bool lengkap = module.isComplete;
    final Color color = lengkap ? AppTheme.success : AppTheme.warning;
    final String keterangan = lengkap
        ? (module.completeNote ?? 'Sudah lengkap')
        : 'Belum diisi: ${module.missing.join(', ')}';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: lengkap
            ? AppTheme.tintBackground(
                context,
                AppTheme.success,
                AppTheme.menuKeamananBg,
              )
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              lengkap ? Icons.check_rounded : icon,
              size: 15,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '$nomor. ${module.title}',
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontSize: AppTheme.fontIsiKecil,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  keterangan,
                  style: TextStyle(
                    color: lengkap
                        ? AppTheme.textSecondary(context)
                        : AppTheme.tintForeground(context, AppTheme.warning),
                    fontSize: AppTheme.fontKeterangan,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
