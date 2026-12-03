import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';
import 'package:ipardasbor/shared/charts/rank_processor.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart' show showInfoSheet;

/// Merender grafik peringkat sesuai [RankOptions.shape]: semua item (tanpa
/// batas Top N kecuali dipilih), terurut dan tersaring sesuai opsi.
class RankChartView extends StatelessWidget {
  const RankChartView({
    super.key,
    required this.dataset,
    required this.options,
  });

  final RankDataset dataset;
  final RankOptions options;

  bool get _sebagian => dataset.sebagian;

  String _persen(double rasio) => '${(rasio * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    if (!dataset.hasChart) {
      return const _Pesan('Data grafik tidak tersedia.');
    }

    final RankResult result = processRank(dataset, options);
    if (result.rows.isEmpty) {
      return const _Pesan('Tidak ada data yang cocok dengan filter.');
    }

    final ChartSeriesData data = dataset.data;
    final bool horizontal = options.shape == RankChartShape.horizontal;

    double maks = 0;
    if (horizontal) {
      for (final RankRow row in result.rows) {
        for (final int i in result.visible) {
          maks = math.max(maks, row.values[i]);
        }
      }
    } else if (!_sebagian) {
      for (final RankRow row in result.rows) {
        maks = math.max(maks, row.values[result.focus]);
      }
    }
    if (maks <= 0) maks = 1;

    final String disaring = result.totalMatching < result.totalAll
        ? ' (disaring dari ${result.totalAll})'
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '${result.rows.length} dari ${result.totalMatching} '
          '${dataset.itemLabel}$disaring. Diurutkan menurut '
          '${describeRankSort(dataset, result, options)}.',
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontIsiKecil,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        if (horizontal) ...<Widget>[
          _legenda(context, data, result.visible),
          const SizedBox(height: 10),
        ],
        for (final RankRow row in result.rows) ...<Widget>[
          horizontal
              ? _barisBatang(context, row, result, maks)
              : _barisDaftar(context, row, result, maks),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 6),
        Divider(height: 1, color: AppTheme.border(context)),
        const SizedBox(height: 10),
        _total(context, result),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Legenda
  // ---------------------------------------------------------------------

  Widget _legenda(
    BuildContext context,
    ChartSeriesData data,
    List<int> visible,
  ) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: <Widget>[
        for (final int i in visible)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: data.series[i].color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                data.series[i].name,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontKeterangan,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Bentuk: daftar berlatar batang
  // ---------------------------------------------------------------------

  Widget _barisDaftar(
    BuildContext context,
    RankRow row,
    RankResult result,
    double maks,
  ) {
    final ChartSeriesData data = dataset.data;
    final BarSeries fokus = data.series[result.focus];
    final double nilai = row.values[result.focus];

    final double rasio = _sebagian
        ? row.percent(result.focus)
        : nilai / maks;
    final double isi = nilai > 0 && rasio < 0.02 ? 0.02 : rasio.clamp(0.0, 1.0);

    final String tulisan = _sebagian
        ? _persen(rasio)
        : formatNumber(nilai.round());

    final Iterable<int> rincian = _sebagian
        ? result.visible
        : result.visible.where((int i) => i != result.focus);
    final String detail = rincian
        .map(
          (int i) =>
              '${data.series[i].name} ${formatNumber(row.values[i].round())}',
        )
        .join('  •  ');

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _rincian(context, row),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: isi,
                heightFactor: 1,
                child: ColoredBox(color: fokus.color.withValues(alpha: 0.16)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          row.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppTheme.textColor(context),
                            fontSize: AppTheme.fontIsi,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tulisan,
                        style: TextStyle(
                          color: AppTheme.textColor(context),
                          fontSize: AppTheme.fontIsi,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (detail.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontKeterangan,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Bentuk: batang horizontal (satu batang per seri)
  // ---------------------------------------------------------------------

  Widget _barisBatang(
    BuildContext context,
    RankRow row,
    RankResult result,
    double maks,
  ) {
    final ChartSeriesData data = dataset.data;
    final double jumlah = row.sum;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _rincian(context, row),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                row.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontIsi,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              for (final int i in result.visible)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _Batang(
                          rasio: row.values[i] / maks,
                          color: data.series[i].color,
                          muted: AppTheme.surfaceMuted(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: _sebagian ? 88 : 56,
                        child: Text(
                          _sebagian && jumlah > 0
                              ? '${formatNumber(row.values[i].round())} '
                                    '(${_persen(row.values[i] / jumlah)})'
                              : formatNumber(row.values[i].round()),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: AppTheme.textColor(context),
                            fontSize: AppTheme.fontKeterangan,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Total (dihitung dari semua item, bukan hanya yang tampil)
  // ---------------------------------------------------------------------

  Widget _total(BuildContext context, RankResult result) {
    final ChartSeriesData data = dataset.data;
    final int n = data.labels.length;

    double jumlahSeri(BarSeries s) {
      double sum = 0;
      for (int i = 0; i < n; i++) {
        sum += i < s.values.length ? s.values[i] : 0;
      }
      return sum;
    }

    final double semua = data.series.fold<double>(
      0,
      (double sum, BarSeries s) => sum + jumlahSeri(s),
    );
    final double nilaiFokus = jumlahSeri(data.series[result.focus]);

    final String tulisan = _sebagian
        ? (semua <= 0 ? '0%' : _persen(nilaiFokus / semua))
        : formatNumber(nilaiFokus.round());

    final Iterable<int> rincian = _sebagian
        ? result.visible
        : result.visible.where((int i) => i != result.focus);
    final String detail = rincian
        .map(
          (int i) =>
              '${data.series[i].name} '
              '${formatNumber(jumlahSeri(data.series[i]).round())}',
        )
        .join('  •  ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontSize: AppTheme.fontJudulKartu,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                tulisan,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontJudulKartu,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (detail.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              detail,
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontKeterangan,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Rincian satu item
  // ---------------------------------------------------------------------

  void _rincian(BuildContext context, RankRow row) {
    final ChartSeriesData data = dataset.data;
    final double jumlah = row.sum;

    showInfoSheet<void>(
      context,
      builder: (BuildContext sheet) => <Widget>[
        Text(
          row.label,
          style: TextStyle(
            fontSize: AppTheme.fontJudulHalaman,
            fontWeight: FontWeight.w700,
            color: AppTheme.textColor(sheet),
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < data.series.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: data.series[i].color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    data.series[i].name,
                    style: TextStyle(
                      color: AppTheme.textColor(sheet),
                      fontSize: AppTheme.fontIsi,
                    ),
                  ),
                ),
                Text(
                  _sebagian && jumlah > 0
                      ? '${formatNumber(row.values[i].round())}  '
                            '(${_persen(row.values[i] / jumlah)})'
                      : formatNumber(row.values[i].round()),
                  style: TextStyle(
                    color: AppTheme.textColor(sheet),
                    fontSize: AppTheme.fontIsi,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Batang extends StatelessWidget {
  const _Batang({
    required this.rasio,
    required this.color,
    required this.muted,
  });

  final double rasio;
  final Color color;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final double isi = rasio > 0 && rasio < 0.015
        ? 0.015
        : rasio.clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: ColoredBox(color: muted)),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: isi,
                heightFactor: 1,
                child: ColoredBox(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pesan extends StatelessWidget {
  const _Pesan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          teks,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontIsi,
          ),
        ),
      ),
    );
  }
}