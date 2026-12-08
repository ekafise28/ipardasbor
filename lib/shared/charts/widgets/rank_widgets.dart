import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/models/chart_series.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart' show showInfoSheet;

double _jumlah(List<double> v) =>
    v.fold<double>(0, (double a, double b) => a + b);

// _rincianTeks
String _rincianTeks(List<BarSeries> series, List<double> nilai) => <String>[
  for (int i = 0; i < series.length; i++)
    '${series[i].name} ${series[i].fmt(nilai[i])}',
].join('  •  ');

class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.series});

  final List<BarSeries> series;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: <Widget>[
        for (final BarSeries s in series)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: s.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                s.name,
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
}

/// Batang tumpuk mendatar. Panjangnya = total / [maks].
class StackedBar extends StatelessWidget {
  const StackedBar({
    super.key,
    required this.series,
    required this.nilai,
    required this.maks,
    this.tinggi = 8,
  });

  final List<BarSeries> series;
  final List<double> nilai;
  final double maks;
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    final double rasio = maks <= 0
        ? 0
        : (_jumlah(nilai) / maks).clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: double.infinity,
        height: tinggi,
        color: AppTheme.surfaceMuted(context),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: rasio,
          heightFactor: 1,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < series.length; i++)
                if (nilai[i] > 0)
                  Expanded(
                    flex: math.max(1, nilai[i].round()),
                    child: ColoredBox(color: series[i].color),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu item: nama, total, batang tumpuk, rincian angka.
class RankItemTile extends StatelessWidget {
  const RankItemTile({
    super.key,
    required this.label,
    required this.series,
    required this.nilai,
    required this.maks,
    this.onTap,
  });

  final String label;
  final List<BarSeries> series;
  final List<double> nilai;
  final double maks;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextStyle tebal = TextStyle(
      color: AppTheme.textColor(context),
      fontSize: AppTheme.fontIsi,
      fontWeight: FontWeight.w700,
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tebal,
                  ),
                ),
                if (series.bolehDijumlah) ...<Widget>[
                  const SizedBox(width: 8),
                  Text(series.first.fmt(_jumlah(nilai)), style: tebal),
                ],
              ],
            ),
            const SizedBox(height: 5),
            if (series.bolehDijumlah)
              StackedBar(series: series, nilai: nilai, maks: maks)
            else
              for (int i = 0; i < series.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: StackedBar(
                    series: <BarSeries>[series[i]],
                    nilai: <double>[nilai[i]],
                    maks: maks,
                  ),
                ),
            const SizedBox(height: 4),
            Text(
              _rincianTeks(series, nilai),
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontKeterangan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RankTotal extends StatelessWidget {
  const RankTotal({
    super.key,
    required this.series,
    required this.nilai,
    this.judul = 'Total',
  });

  final String judul;
  final List<BarSeries> series;
  final List<double> nilai;

  @override
  Widget build(BuildContext context) {
    final TextStyle tebal = TextStyle(
      color: AppTheme.textColor(context),
      fontSize: AppTheme.fontJudulKartu,
      fontWeight: FontWeight.w700,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(judul, style: tebal)),
            if (series.bolehDijumlah)
              Text(series.first.fmt(_jumlah(nilai)), style: tebal),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          _rincianTeks(series, nilai),
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontKeterangan,
          ),
        ),
      ],
    );
  }
}

/// Rincian satu item, dipakai di sheet dan di kartu bawah grafik.
class RankDetail extends StatelessWidget {
  const RankDetail({
    super.key,
    required this.label,
    required this.series,
    required this.nilai,
  });

  final String label;
  final List<BarSeries> series;
  final List<double> nilai;

  Widget _baris(BuildContext context, String nama, String teks, Color? warna) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: <Widget>[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              nama,
              style: TextStyle(
                color: AppTheme.textColor(context),
                fontSize: AppTheme.fontIsi,
              ),
            ),
          ),
          Text(
            teks,
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontIsi,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: AppTheme.textColor(context),
            fontSize: AppTheme.fontJudulKartu,
            fontWeight: FontWeight.w700,
          ),
        ),
        for (int i = 0; i < series.length; i++)
          _baris(
            context,
            series[i].name,
            series[i].fmt(nilai[i]),
            series[i].color,
          ),
        if (series.length > 1 && series.bolehDijumlah)
          _baris(context, 'Total', series.first.fmt(_jumlah(nilai)), null),
      ],
    );
  }
}

void showRankDetail(
  BuildContext context, {
  required String label,
  required List<BarSeries> series,
  required List<double> nilai,
}) {
  showInfoSheet<void>(
    context,
    builder: (BuildContext _) => <Widget>[
      RankDetail(label: label, series: series, nilai: nilai),
    ],
  );
}
