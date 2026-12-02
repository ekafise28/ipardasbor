import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/detail_cards.dart' show DetailCard;
import 'package:ipardasbor/shared/widgets/legend_chip.dart';

import '../models/okupansi_hotel_data.dart';

/// Grafik garis okupansi per bulan (Jan-Des). Satu garis = satu provinsi
/// pada satu tahun. Ketuk legenda untuk menyembunyikan/menampilkan garis.
/// Bulan tanpa data memutus garis, bukan dianggap 0.
class OkupansiTrendChart extends StatefulWidget {
  const OkupansiTrendChart({
    super.key,
    required this.series,
    this.seriesDipotong = false,
    this.totalSeries = 0,
  });

  final List<OkupansiSeries> series;
  final bool seriesDipotong;
  final int totalSeries;

  @override
  State<OkupansiTrendChart> createState() => _OkupansiTrendChartState();
}

class _OkupansiTrendChartState extends State<OkupansiTrendChart> {
  final Set<String> _sembunyi = <String>{};

  void _toggle(OkupansiSeries s) {
    final String k = s.kunci;
    setState(
      () => _sembunyi.contains(k) ? _sembunyi.remove(k) : _sembunyi.add(k),
    );
  }

  LineChartBarData _garis(OkupansiSeries s, Color warna) {
    return LineChartBarData(
      spots: <FlSpot>[
        for (int i = 0; i < 12; i++)
          s.values[i] == null
              ? FlSpot.nullSpot
              : FlSpot(i.toDouble(), s.values[i]!),
      ],
      color: warna,
      barWidth: s.nasional ? 2 : 2.5,
      dashArray: s.nasional ? <int>[6, 4] : null,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(show: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<OkupansiSeries> semua = widget.series;

    // Pasangan (deret, warna) yang sedang tampil. Warna ditentukan oleh
    // posisi di daftar lengkap, jadi tidak berubah saat ada yang disembunyikan.
    final List<(OkupansiSeries, Color)> tampil = <(OkupansiSeries, Color)>[
      for (int i = 0; i < semua.length; i++)
        if (!_sembunyi.contains(semua[i].kunci))
          (semua[i], AppTheme.warnaDeret(i, nasional: semua[i].nasional)),
    ];

    double? tertinggi;
    for (final (OkupansiSeries s, Color _) in tampil) {
      for (final double? v in s.values) {
        if (v != null && (tertinggi == null || v > tertinggi)) tertinggi = v;
      }
    }
    final double maxY = tertinggi == null
        ? 100
        : math.min(100, ((tertinggi / 10).ceil() * 10 + 10).toDouble());
    final double interval = maxY > 60 ? 20 : 10;

    return DetailCard(
      icon: Icons.show_chart_rounded,
      title: 'Okupansi per Bulan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 10),
          if (semua.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada data okupansi untuk pilihan ini.',
                  style: TextStyle(color: AppTheme.textSecondary(context)),
                ),
              ),
            )
          else ...<Widget>[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (int i = 0; i < semua.length; i++)
                  LegendChip(
                    label: semua[i].label,
                    warna: AppTheme.warnaDeret(i, nasional: semua[i].nasional),
                    aktif: !_sembunyi.contains(semua[i].kunci),
                    putus: semua[i].nasional,
                    onTap: () => _toggle(semua[i]),
                  ),
              ],
            ),
            if (widget.seriesDipotong)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Menampilkan ${semua.where((OkupansiSeries s) => !s.nasional).length} '
                  'dari ${widget.totalSeries} deret teratas. Persempit filter '
                  'untuk melihat yang lain.',
                  style: TextStyle(
                    fontSize: AppTheme.fontKeterangan,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            if (tampil.isEmpty)
              SizedBox(
                height: 120,
                child: Center(
                  child: Text(
                    'Ketuk legenda untuk menampilkan garis.',
                    style: TextStyle(color: AppTheme.textSecondary(context)),
                  ),
                ),
              )
            else
              SizedBox(
                height: 260,
                child: Padding(
                  padding: const EdgeInsets.only(right: 10, top: 6),
                  child: LineChart(_data(context, tampil, maxY, interval)),
                ),
              ),
          ],
        ],
      ),
    );
  }

  LineChartData _data(
    BuildContext context,
    List<(OkupansiSeries, Color)> tampil,
    double maxY,
    double interval,
  ) {
    final TextStyle sumbu = TextStyle(
      fontSize: AppTheme.fontSumbu,
      color: AppTheme.textSecondary(context),
    );

    return LineChartData(
      minX: 0,
      maxX: 11,
      minY: 0,
      maxY: maxY,
      borderData: FlBorderData(show: false),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (double _) =>
            FlLine(color: AppTheme.border(context), strokeWidth: 0.5),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 38,
            interval: interval,
            getTitlesWidget: (double v, TitleMeta meta) {
              if (v > maxY + 0.001) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                child: Text('${v.toInt()}%', style: sumbu),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            interval: 1,
            getTitlesWidget: (double v, TitleMeta meta) {
              final int i = v.toInt();
              if (i < 0 || i > 11 || v != i.toDouble()) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                child: Text(bulanSingkat[i], style: sumbu),
              );
            },
          ),
        ),
      ),
      lineBarsData: <LineChartBarData>[
        for (final (OkupansiSeries s, Color w) in tampil) _garis(s, w),
      ],
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (List<LineBarSpot> spots) {
            const TextStyle putih = TextStyle(
              color: Colors.white,
              fontSize: AppTheme.fontKeterangan,
              fontWeight: FontWeight.w700,
            );
            return <LineTooltipItem?>[
              for (int n = 0; n < spots.length; n++)
                () {
                  final (OkupansiSeries s, Color w) = tampil[spots[n].barIndex];
                  final String bulan = namaBulan[spots[n].x.toInt()];
                  return LineTooltipItem(
                    n == 0 ? '$bulan\n' : '',
                    putih,
                    children: <TextSpan>[
                      TextSpan(
                        text: '● ',
                        style: TextStyle(color: w),
                      ),
                      TextSpan(
                        text:
                            '${s.label}: ${formatPersen(spots[n].y, desimal: 2)}',
                        style: putih.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ],
                  );
                }(),
            ];
          },
        ),
      ),
    );
  }
}
