import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/utils/json_parse.dart';
import 'package:ipardasbor/shared/widgets/detail_cards.dart' show DetailCard;

/// Satu deret grafik bulanan: nilai Jan-Des untuk satu provinsi (atau pintu,
/// atau INDONESIA) pada satu tahun. [values] selalu 12 elemen,
/// null = belum ada data bulan itu (garis putus, bukan 0).
///
/// Menggantikan deret lama di BPS, hotel, dan dashboard operasional.
class MonthlySeries {
  const MonthlySeries({
    required this.label,
    required this.provinsi,
    required this.tahun,
    required this.values,
    this.nasional = false,
    this.total = 0,
    this.rataRata = 0,
  });

  final String label;
  final String provinsi;
  final int tahun;
  final List<double?> values;
  final bool nasional;

  /// Jumlah setahun (wisatawan). 0 bila server tidak mengirimnya.
  final double total;

  /// Rata-rata setahun (okupansi). 0 bila server tidak mengirimnya.
  final double rataRata;

  /// Kunci unik deret (provinsi + tahun).
  String get kunci => '$provinsi|$tahun';

  /// Bentuk JSON deret provinsi/pintu. Nama kunci yang dikenal:
  /// provinsi|province, tahun|year, values|months|data.
  factory MonthlySeries.fromJson(Map<String, dynamic> j) => MonthlySeries(
    label: asString(j['label'], '-'),
    provinsi: asString(j['provinsi'] ?? j['province'], '-'),
    tahun: asInt(j['tahun'] ?? j['year']),
    values: duaBelasDouble(j['values'] ?? j['months'] ?? j['data']),
    nasional: j['nasional'] == true,
    total: asDouble(j['total']),
    rataRata: asDouble(j['rata_rata']),
  );

  /// Bentuk JSON `{tahun, data}` (satu garis per tahun, tanpa provinsi).
  factory MonthlySeries.tahunan(Map<String, dynamic> j) {
    final int tahun = asInt(j['tahun']);
    return MonthlySeries(
      label: '$tahun',
      provinsi: '',
      tahun: tahun,
      values: duaBelasDouble(j['data']),
    );
  }
}

/// Kartu grafik garis per bulan (Jan-Des) dari [MonthlySeries]: satu garis
/// per deret, ketuk legenda untuk menyembunyikan. Dipakai halaman BPS dan
/// hotel. Deret nasional digambar putus-putus dan berwarna abu-biru.
class MonthlyLineCard extends StatelessWidget {
  const MonthlyLineCard({
    super.key,
    required this.title,
    required this.series,
    this.icon = Icons.show_chart_rounded,
    this.scale = ChartScale.angka,
    this.emptyMessage = 'Belum ada data untuk pilihan ini.',
    this.seriesDipotong = false,
    this.totalSeries = 0,
    this.catatan,
  });

  final String title;
  final IconData icon;
  final List<MonthlySeries> series;
  final ChartScale scale;
  final String emptyMessage;
  final bool seriesDipotong;

  /// Jumlah deret (selain nasional) sebelum dipotong server.
  final int totalSeries;

  /// Catatan kecil di bawah legenda, mis. "2026: Jan–Jun".
  final String? catatan;

  @override
  Widget build(BuildContext context) {
    final int bukanNasional = series
        .where((MonthlySeries s) => !s.nasional)
        .length;

    return DetailCard(
      icon: icon,
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 10),
          if (series.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  emptyMessage,
                  style: TextStyle(color: AppTheme.textSecondary(context)),
                ),
              ),
            )
          else
            SeriesLineChart(
              labels: bulanSingkat,
              tooltipLabels: namaBulan,
              scale: scale,
              series: <LineSeriesData>[
                for (int i = 0; i < series.length; i++)
                  LineSeriesData(
                    id: series[i].kunci,
                    label: series[i].label,
                    color: AppTheme.warnaDeret(i, nasional: series[i].nasional),
                    values: series[i].values,
                    dashed: series[i].nasional,
                  ),
              ],
              belowLegend: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (seriesDipotong)
                    _Catatan(
                      'Menampilkan $bukanNasional dari $totalSeries deret '
                      'teratas. Persempit filter untuk melihat yang lain.',
                    ),
                  if (catatan != null) _Catatan(catatan!),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: AppTheme.fontKeterangan,
          color: AppTheme.textSecondary(context),
        ),
      ),
    );
  }
}

/// Skala sumbu Y dan format angka grafik garis.
enum ChartScale {
  /// Jumlah: jarak sumbu "bulat", label ringkas (1,2 jt).
  angka,

  /// Persen yang menyesuaikan data (maksimal 100).
  persen,

  /// Persen dengan sumbu tetap 0-100 (seperti web).
  persen100,
}

/// Satu garis. [values] sejajar dengan label sumbu X; null memutus garis.
class LineSeriesData {
  const LineSeriesData({
    required this.label,
    required this.color,
    required this.values,
    this.dashed = false,
    this.id,
  });

  final String label;
  final Color color;
  final List<double?> values;

  /// true = garis putus-putus (deret nasional).
  final bool dashed;

  /// Pembeda saat disembunyikan lewat legenda. Null = [label].
  final String? id;

  String get kunci => id ?? label;
}

/// Grafik garis seragam untuk seluruh aplikasi: garis lurus, titik berwarna,
/// legenda yang bisa diketuk untuk menyembunyikan/menampilkan garis. Warna
/// tiap garis ditentukan pemanggil, jadi tidak berubah saat ada yang
/// disembunyikan.
class SeriesLineChart extends StatefulWidget {
  const SeriesLineChart({
    super.key,
    required this.labels,
    required this.series,
    this.tooltipLabels,
    this.scale = ChartScale.angka,
    this.height = 260,
    this.fill = false,
    this.showLegend = true,
    this.belowLegend,
  });

  /// Label sumbu X, satu per titik.
  final List<String> labels;
  final List<LineSeriesData> series;

  /// Label panjang untuk tooltip (mis. nama bulan lengkap). Null = [labels].
  final List<String>? tooltipLabels;
  final ChartScale scale;
  final double height;

  /// true = area di bawah garis diwarnai (grafik tahunan satu deret).
  final bool fill;
  final bool showLegend;

  /// Widget di bawah legenda (mis. catatan deret dipotong).
  final Widget? belowLegend;

  @override
  State<SeriesLineChart> createState() => _SeriesLineChartState();
}

class _SeriesLineChartState extends State<SeriesLineChart> {
  final Set<String> _sembunyi = <String>{};

  void _toggle(LineSeriesData s) {
    setState(
      () => _sembunyi.contains(s.kunci)
          ? _sembunyi.remove(s.kunci)
          : _sembunyi.add(s.kunci),
    );
  }

  /// (nilai maksimum sumbu, jarak garis) dari nilai tertinggi yang tampil.
  (double, double) _skala(double tertinggi) {
    switch (widget.scale) {
      case ChartScale.persen100:
        return (tertinggi > 100 ? (tertinggi / 20).ceil() * 20.0 : 100.0, 20.0);
      case ChartScale.persen:
        final double maxY = tertinggi <= 0
            ? 100
            : math.min(100, ((tertinggi / 10).ceil() * 10 + 10).toDouble());
        return (maxY, maxY > 60 ? 20.0 : 10.0);
      case ChartScale.angka:
        final double interval = niceInterval(tertinggi);
        final double maxY = tertinggi <= 0
            ? interval * 4
            : ((tertinggi * 1.1) / interval).ceil() * interval;
        return (maxY, interval);
    }
  }

  String _nilai(double y) => widget.scale == ChartScale.angka
      ? formatNumber(y.round())
      : formatPersen(y, desimal: 2);

  String _sumbu(double v) =>
      widget.scale == ChartScale.angka ? formatRingkas(v) : '${v.toInt()}%';

  LineChartBarData _garis(LineSeriesData s) {
    return LineChartBarData(
      spots: <FlSpot>[
        for (int i = 0; i < widget.labels.length; i++)
          i < s.values.length && s.values[i] != null
              ? FlSpot(i.toDouble(), s.values[i]!)
              : FlSpot.nullSpot,
      ],
      color: s.color,
      barWidth: s.dashed ? 2 : 2.5,
      dashArray: s.dashed ? <int>[6, 4] : null,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(
        show: widget.fill,
        color: s.color.withValues(alpha: 0.12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<LineSeriesData> tampil = <LineSeriesData>[
      for (final LineSeriesData s in widget.series)
        if (!_sembunyi.contains(s.kunci)) s,
    ];

    double tertinggi = 0;
    for (final LineSeriesData s in tampil) {
      for (final double? v in s.values) {
        if (v != null && v > tertinggi) tertinggi = v;
      }
    }
    final (double maxY, double interval) = _skala(tertinggi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.showLegend)
          // Deret bisa banyak (provinsi): legenda digulir di kotak sendiri.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 130),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final LineSeriesData s in widget.series)
                    LegendChip(
                      label: s.label,
                      warna: s.color,
                      aktif: !_sembunyi.contains(s.kunci),
                      putus: s.dashed,
                      onTap: () => _toggle(s),
                    ),
                ],
              ),
            ),
          ),
        if (widget.belowLegend != null) widget.belowLegend!,
        if (widget.showLegend) const SizedBox(height: 14),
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
            height: widget.height,
            child: Padding(
              padding: const EdgeInsets.only(right: 10, top: 6),
              child: LineChart(_data(context, tampil, maxY, interval)),
            ),
          ),
      ],
    );
  }

  LineChartData _data(
    BuildContext context,
    List<LineSeriesData> tampil,
    double maxY,
    double interval,
  ) {
    final TextStyle sumbu = TextStyle(
      fontSize: AppTheme.fontSumbu,
      color: AppTheme.textSecondary(context),
    );
    final int n = widget.labels.length;
    final List<String> tips = widget.tooltipLabels ?? widget.labels;
    final bool persen = widget.scale != ChartScale.angka;

    return LineChartData(
      minX: 0,
      maxX: n < 2 ? 1 : (n - 1).toDouble(),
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
            reservedSize: persen ? 38 : 44,
            interval: interval,
            getTitlesWidget: (double v, TitleMeta meta) {
              if (v > maxY + 0.001) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                child: Text(_sumbu(v), style: sumbu),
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
              if (i < 0 || i >= n || v != i.toDouble()) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                child: Text(widget.labels[i], style: sumbu),
              );
            },
          ),
        ),
      ),
      lineBarsData: <LineChartBarData>[for (final s in tampil) _garis(s)],
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (List<LineBarSpot> spots) {
            const TextStyle putih = TextStyle(
              color: Colors.white,
              fontSize: AppTheme.fontKeterangan,
              fontWeight: FontWeight.w700,
            );
            return <LineTooltipItem?>[
              for (int k = 0; k < spots.length; k++)
                () {
                  final LineSeriesData s = tampil[spots[k].barIndex];
                  final int i = spots[k].x.toInt();
                  final String waktu = i >= 0 && i < tips.length ? tips[i] : '';
                  return LineTooltipItem(
                    k == 0 ? '$waktu\n' : '',
                    putih,
                    children: <TextSpan>[
                      TextSpan(
                        text: '● ',
                        style: TextStyle(color: s.color),
                      ),
                      TextSpan(
                        text: '${s.label}: ${_nilai(spots[k].y)}',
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

/// Chip legenda grafik: ketuk untuk menyembunyikan/menampilkan satu garis.
/// [putus] true = garis putus-putus (deret nasional), ditandai kotak pipih.
class LegendChip extends StatelessWidget {
  const LegendChip({
    super.key,
    required this.label,
    required this.warna,
    required this.aktif,
    required this.onTap,
    this.putus = false,
  });

  final String label;
  final Color warna;
  final bool aktif;
  final bool putus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: aktif,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 230),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: aktif ? warna.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: aktif ? warna : AppTheme.border(context),
              width: 0.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: putus ? 12 : 9,
                height: putus ? 3 : 9,
                decoration: BoxDecoration(
                  color: aktif ? warna : AppTheme.textMuted,
                  shape: putus ? BoxShape.rectangle : BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTheme.fontKeterangan,
                    fontWeight: FontWeight.w700,
                    decoration: aktif ? null : TextDecoration.lineThrough,
                    color: aktif
                        ? AppTheme.textColor(context)
                        : AppTheme.textSecondary(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
