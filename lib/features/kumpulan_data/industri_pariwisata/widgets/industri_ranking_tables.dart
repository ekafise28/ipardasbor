// Seksi "Peringkat Usaha": 4 tabel Top 20 (Jenis Usaha, KBLI, Provinsi,
// Kabupaten/Kota). Padanan blok executive-table di index.blade.php.
//
// Tiap tabel punya status sendiri (memuat / berhasil / gagal), jadi yang
// lambat atau gagal tidak menahan tabel lain dan bisa dicoba lagi sendiri.

import 'package:flutter/material.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/models/industri_ranking.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/widgets/industri_charts.dart';
import 'package:ipardasbor/shared/charts/dashboard_detail_page.dart';
import 'package:ipardasbor/shared/charts/models/rank_data.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';

import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart' show TintChip;
import 'package:ipardasbor/shared/widgets/skeleton.dart'
    show SkeletonShimmer, SkeletonBox;

enum IndustriRankingStatus { loading, success, error }

/// Keadaan satu tabel peringkat. Awalnya "memuat".
class IndustriRankingState {
  const IndustriRankingState({
    this.status = IndustriRankingStatus.loading,
    this.rows = const <IndustriRankingRow>[],
  });

  final IndustriRankingStatus status;
  final List<IndustriRankingRow> rows;
}

class IndustriRankingSectionView extends StatelessWidget {
  const IndustriRankingSectionView({
    super.key,
    required this.states,
    required this.onRetry,
  });

  final Map<IndustriRankingSection, IndustriRankingState> states;

  /// Dipanggil saat tombol "Coba lagi" ditekan di salah satu tabel.
  final ValueChanged<IndustriRankingSection> onRetry;

  static const List<
    ({
      IndustriRankingSection section,
      String kicker,
      String title,
      String header,
      String itemLabel,
    })
  >
  _configs = [
    (
      section: IndustriRankingSection.pariwisata,
      kicker: 'Kategori',
      title: 'Jenis Usaha Pariwisata',
      header: 'Jenis Usaha',
      itemLabel: 'jenis usaha',
    ),
    (
      section: IndustriRankingSection.kbli,
      kicker: 'Klasifikasi',
      title: 'Kode KBLI',
      header: 'KBLI dan Judul',
      itemLabel: 'KBLI',
    ),
    (
      section: IndustriRankingSection.provinsi,
      kicker: 'Wilayah',
      title: 'Provinsi',
      header: 'Provinsi',
      itemLabel: 'provinsi',
    ),
    (
      section: IndustriRankingSection.kota,
      kicker: 'Wilayah',
      title: 'Kabupaten/Kota',
      header: 'Kabupaten/Kota',
      itemLabel: 'kabupaten/kota',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const IndustriSectionTitle(
          title: 'Peringkat Usaha',
          subtitle:
              '20 kategori dengan jumlah usaha terbesar berdasarkan filter aktif.',
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < _configs.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 14),
          _RankingCard(
            itemLabel: _configs[i].itemLabel,
            section: _configs[i].section,
            kicker: _configs[i].kicker,
            title: _configs[i].title,
            header: _configs[i].header,
            state: states[_configs[i].section] ?? const IndustriRankingState(),
            onRetry: () => onRetry(_configs[i].section),
          ),
        ],
      ],
    );
  }
}

class _RankingCard extends StatelessWidget {
  const _RankingCard({
    required this.section,
    required this.kicker,
    required this.title,
    required this.header,
    required this.state,
    required this.onRetry,
    required this.itemLabel,
  });

  final IndustriRankingSection section;
  final String kicker;
  final String title;
  final String header;
  final IndustriRankingState state;
  final VoidCallback onRetry;
  final String itemLabel;

  RankDataset _dataset() => RankDataset.satuSeri(
    title: title,
    subtitle:
        '20 kategori dengan jumlah usaha terbesar berdasarkan filter aktif.',
    itemLabel: itemLabel,
    itemHeader: header,
    valueHeader: 'Jumlah Usaha',
    labels: <String>[
      for (final IndustriRankingRow r in state.rows)
        r.code == null ? r.label : '${r.code} — ${r.label}',
    ],
    values: <double>[
      for (final IndustriRankingRow r in state.rows) r.total.toDouble(),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(color: AppTheme.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      kicker.toUpperCase(),
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: AppTheme.fontKeterangan,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: TextStyle(
                        color: AppTheme.textColor(context),
                        fontSize: AppTheme.fontJudulKartu,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const TintChip(label: 'Top 20', color: AppTheme.primaryColor),
                  if (state.status == IndustriRankingStatus.success &&
                      state.rows.isNotEmpty)
                    IconButton(
                      tooltip: 'Lihat rincian',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.analytics_outlined, size: 20),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              DashboardDetailPage(dataset: _dataset()),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          _buildBody(context),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (state.status) {
      case IndustriRankingStatus.loading:
        return _buildLoading();
      case IndustriRankingStatus.error:
        return _buildMessage(
          context,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Data gagal dimuat.',
                style: TextStyle(
                  color: AppTheme.tintForeground(context, AppTheme.danger),
                  fontSize: AppTheme.fontIsiKecil,
                ),
              ),
              TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
            ],
          ),
        );
      case IndustriRankingStatus.success:
        if (state.rows.isEmpty) {
          return _buildMessage(
            context,
            child: Text(
              'Tidak ada data untuk filter ini.',
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontIsiKecil,
              ),
            ),
          );
        }
        return _buildTable(context);
    }
  }

  Widget _buildLoading() {
    return const SkeletonShimmer(
      child: Column(
        children: <Widget>[
          SkeletonBox(height: 34, radius: 10),
          SizedBox(height: 8),
          SkeletonBox(height: 34, radius: 10),
          SizedBox(height: 8),
          SkeletonBox(height: 34, radius: 10),
          SizedBox(height: 8),
          SkeletonBox(height: 34, radius: 10),
        ],
      ),
    );
  }

  Widget _buildMessage(BuildContext context, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.border(context), width: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(child: child),
    );
  }

  Widget _buildTable(BuildContext context) {
    final Color border = AppTheme.border(context);
    final TextStyle styleHeader = TextStyle(
      color: AppTheme.textSecondary(context),
      fontSize: AppTheme.fontKeterangan,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
    );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: border, width: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              color: AppTheme.surfaceMuted(context),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: <Widget>[
                  SizedBox(width: 34, child: Text('#', style: styleHeader)),
                  Expanded(
                    child: Text(header.toUpperCase(), style: styleHeader),
                  ),
                  Text('TOTAL', style: styleHeader),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < state.rows.length; i++)
                      _buildRow(context, i, state.rows[i], border),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    int index,
    IndustriRankingRow row,
    Color border,
  ) {
    final bool adaKode =
        section == IndustriRankingSection.kbli && row.code != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        border: index == state.rows.length - 1
            ? null
            : Border(bottom: BorderSide(color: border, width: 0.5)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.surfaceMuted(context),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontKeterangan,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: adaKode
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        row.code!,
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: AppTheme.fontKeterangan,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        row.label,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textColor(context),
                          fontSize: AppTheme.fontIsiKecil,
                        ),
                      ),
                    ],
                  )
                : Text(
                    row.label,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textColor(context),
                      fontSize: AppTheme.fontIsiKecil,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Text(
            formatNumber(row.total),
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontSize: AppTheme.fontIsiKecil,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
