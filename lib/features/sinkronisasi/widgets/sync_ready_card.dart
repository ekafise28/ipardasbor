import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/offline/non_oss_local_data.dart';
import 'package:ipardasbor/features/sinkronisasi/widgets/sync_formatters.dart'
    show
        jenisProdukLabel,
        jenisUsahaLabel,
        tanggalPengawasanOf,
        alamatOf,
        hasGps;
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart';

/// Kartu satu data yang siap dikirim (status PENDING) atau yang gagal
/// terkirim (FAILED). Selalu terbuka, tanpa expand.
class SyncReadyCard extends StatelessWidget {
  const SyncReadyCard({
    super.key,
    required this.data,
    required this.produkLabels,
    required this.syncing,
    required this.onOpenDetail,
    required this.onSync,
  });

  final NonOssLocalData data;

  /// Peta bidang -> (kode produk -> label), untuk menampilkan nama jenis
  /// produk. Boleh kosong; barisnya cukup tidak tampil.
  final Map<String, Map<String, String>> produkLabels;

  final bool syncing;
  final VoidCallback onOpenDetail;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final bool failed = data.isFailed;
    final Color statusColor = failed ? AppTheme.danger : AppTheme.success;
    final String statusLabel = failed ? 'GAGAL' : 'SIAP SYNC';
    final String? produk = jenisProdukLabel(data, produkLabels);
    final int jumlahFoto = data.photoPaths.length;

    return StripCard(
      stripColor: statusColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.tintBackground(
                    context,
                    AppTheme.primaryColor,
                    AppTheme.menuDashboardBg,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Color.fromARGB(255, 75, 79, 83),
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  data.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontSize: AppTheme.fontJudulKartu,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TintChip(label: statusLabel, color: statusColor, titik: true),
            ],
          ),
          const SizedBox(height: 12),
          MutedPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              children: <Widget>[
                _InfoRow(label: 'Jenis', value: jenisUsahaLabel(data)),
                if (produk != null) _InfoRow(label: 'Produk', value: produk),
                _InfoRow(
                  label: 'Tanggal Pengawasan',
                  value: formatTanggalAngka(tanggalPengawasanOf(data)),
                ),
                _InfoRow(label: 'Alamat', value: alamatOf(data), maxLines: 3),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: <Widget>[
              _MiniInfo(
                icon: Icons.photo_camera_outlined,
                label: '$jumlahFoto Foto',
              ),
              if (hasGps(data))
                const _MiniInfo(
                  icon: Icons.gps_fixed_rounded,
                  label: 'Ada GPS',
                ),
            ],
          ),
          if (failed && data.lastError != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.tintBackground(
                  context,
                  AppTheme.danger,
                  AppTheme.dangerBackground,
                ),
                borderRadius: BorderRadius.circular(10), // 12 -> 10
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppTheme.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data.lastError!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        // "const" dihapus
                        color: AppTheme.tintForeground(
                          context,
                          AppTheme.danger,
                        ), // sebelumnya AppTheme.danger
                        fontSize: AppTheme.fontKeterangan,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenDetail,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Lihat Detail'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: syncing ? null : onSync,
                  icon: syncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: Text(failed ? 'Coba Lagi' : 'Sync Data Ini'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.maxLines = 2});

  final String label;
  final String value;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontKeterangan,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.textColor(context),
                fontSize: AppTheme.fontIsiKecil,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: AppTheme.textSecondary(context)),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontKeterangan,
          ),
        ),
      ],
    );
  }
}
