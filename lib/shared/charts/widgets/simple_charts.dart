import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';

/// Donat komposisi: satu irisan per item. Ketuk irisan untuk menampilkan
/// nama, nilai, dan persentasenya di tengah. Warna mengikuti palet deret.
class DonutChart extends StatefulWidget {
  const DonutChart({
    super.key,
    required this.labels,
    required this.values,
    this.height = 250,
  });

  final List<String> labels;
  final List<double> values;
  final double height;

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final List<String> labels = widget.labels;
    final List<double> values = widget.values;
    final double h = widget.height;
    final double total = values.fold<double>(0, (double a, double b) => a + b);

    final bool terpilih =
        _touched >= 0 && _touched < labels.length && _touched < values.length;
    final String judul = terpilih ? labels[_touched] : 'Total';
    final double nilai = terpilih ? values[_touched] : total;
    final String? persen = terpilih && total > 0
        ? formatPersen(nilai / total * 100, desimal: 1)
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: h,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: h * 0.28,
                  pieTouchData: PieTouchData(
                    touchCallback:
                        (FlTouchEvent event, PieTouchResponse? response) {
                          final int index =
                              (!event.isInterestedForInteractions ||
                                  response == null ||
                                  response.touchedSection == null)
                              ? -1
                              : response.touchedSection!.touchedSectionIndex;
                          if (index != _touched) {
                            setState(() => _touched = index);
                          }
                        },
                  ),
                  sections: <PieChartSectionData>[
                    for (int i = 0; i < values.length; i++)
                      PieChartSectionData(
                        value: values[i],
                        color: AppTheme.warnaDeret(i),
                        radius: h * (i == _touched ? 0.17 : 0.15),
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              IgnorePointer(
                child: SizedBox(
                  width: h * 0.42,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary(context),
                          fontSize: AppTheme.fontSumbu,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatNumber(nilai.round()),
                          style: TextStyle(
                            color: AppTheme.textColor(context),
                            fontSize: AppTheme.fontJudulHalaman,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (persen != null)
                        Text(
                          persen,
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: AppTheme.fontSumbu,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 6,
          children: <Widget>[
            for (int i = 0; i < labels.length; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.warnaDeret(i),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontSumbu,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class RankBarItem {
  const RankBarItem(this.label, this.value);

  final String label;
  final double value;
}

/// Peringkat batang horizontal satu warna. Panjang batang = nilai / nilai
/// terbesar di daftar. [format] mengubah nilai menjadi teks (default angka
/// bulat dengan titik ribuan).
class RankBars extends StatelessWidget {
  const RankBars({
    super.key,
    required this.items,
    this.color = AppTheme.chartBar,
    this.format,
  });

  final List<RankBarItem> items;
  final Color color;
  final String Function(double)? format;

  @override
  Widget build(BuildContext context) {
    final String Function(double) teks =
        format ?? (double v) => formatNumber(v.round());

    double maks = 0;
    for (final RankBarItem r in items) {
      if (r.value > maks) maks = r.value;
    }

    return Column(
      children: <Widget>[
        for (int i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${i + 1}. ${items[i].label}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textColor(context),
                          fontSize: AppTheme.fontKeterangan,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      teks(items[i].value),
                      style: TextStyle(
                        color: color,
                        fontSize: AppTheme.fontKeterangan,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    children: <Widget>[
                      Container(
                        height: 10,
                        color: AppTheme.surfaceMuted(context),
                      ),
                      FractionallySizedBox(
                        widthFactor: maks <= 0
                            ? 0
                            : (items[i].value / maks).clamp(0.0, 1.0),
                        child: Container(height: 10, color: color),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Satu sel bulan. [fill] null = sel kosong (belum ada data).
class MonthCell {
  const MonthCell({
    required this.text,
    required this.semantik,
    this.fill,
    this.line,
    this.lineWidth = 1,
  });

  /// Teks nilai di dalam sel ("-" bila kosong).
  final String text;

  /// Teks untuk pembaca layar dan tooltip, mis. "Jan: 55,2%".
  final String semantik;
  final Color? fill;
  final Color? line;
  final double lineWidth;
}

/// Grid 12 bulan (4 kolom x 3 baris). Isinya [cells] (12 elemen); pakai
/// [MonthGrid.persen] untuk okupansi dan [MonthGrid.jumlah] untuk jumlah.
class MonthGrid extends StatelessWidget {
  const MonthGrid({super.key, required this.cells});

  /// Persentase okupansi: warna sel mengikuti tingkat okupansi
  /// ([AppTheme.warnaOkupansi]). null = belum ada data.
  factory MonthGrid.persen({Key? key, required List<double?> bulan}) {
    return MonthGrid(
      key: key,
      cells: <MonthCell>[
        for (int i = 0; i < 12; i++)
          if (bulan[i] == null)
            MonthCell(text: '-', semantik: '${bulanSingkat[i]}: belum ada data')
          else
            MonthCell(
              text: formatPersen(bulan[i], desimal: 1),
              semantik:
                  '${bulanSingkat[i]}: ${formatPersen(bulan[i], desimal: 1)}',
              fill: AppTheme.warnaOkupansi(bulan[i]).withValues(alpha: 0.13),
              line: AppTheme.warnaOkupansi(bulan[i]).withValues(alpha: 0.4),
            ),
      ],
    );
  }

  /// Jumlah (mis. wisatawan): warna sel mengikuti besarnya nilai dibanding
  /// bulan tertinggi pada kartu yang sama. null atau 0 = "-".
  factory MonthGrid.jumlah({Key? key, required List<int?> bulan}) {
    int puncak = 0;
    for (final int? v in bulan) {
      if (v != null && v > puncak) puncak = v;
    }

    return MonthGrid(
      key: key,
      cells: <MonthCell>[
        for (int i = 0; i < 12; i++)
          if (bulan[i] == null || bulan[i] == 0 || puncak == 0)
            MonthCell(
              text: '-',
              semantik: '${bulanSingkat[i]}: belum ada data',
              lineWidth: 0.5,
            )
          else
            MonthCell(
              text: formatRingkas(bulan[i]!.toDouble()),
              semantik: '${bulanSingkat[i]}: ${formatNumber(bulan[i]!)}',
              fill: AppTheme.primaryColor.withValues(
                alpha: 0.06 + 0.24 * (bulan[i]! / puncak),
              ),
              line: AppTheme.primaryColor.withValues(alpha: 0.25),
              lineWidth: 0.5,
            ),
      ],
    );
  }

  final List<MonthCell> cells;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (int baris = 0; baris < 3; baris++) ...<Widget>[
          if (baris > 0) const SizedBox(height: 6),
          Row(
            children: <Widget>[
              for (int k = 0; k < 4; k++) ...<Widget>[
                if (k > 0) const SizedBox(width: 6),
                Expanded(
                  child: _SelBulan(
                    nama: bulanSingkat[baris * 4 + k],
                    cell: cells[baris * 4 + k],
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _SelBulan extends StatelessWidget {
  const _SelBulan({required this.nama, required this.cell});

  final String nama;
  final MonthCell cell;

  @override
  Widget build(BuildContext context) {
    final bool kosong = cell.fill == null;

    return Semantics(
      label: cell.semantik,
      excludeSemantics: true,
      child: Tooltip(
        message: cell.semantik,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: cell.fill ?? AppTheme.surfaceMuted(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: cell.line ?? AppTheme.border(context),
              width: cell.lineWidth,
            ),
          ),
          child: Column(
            children: <Widget>[
              Text(
                nama,
                style: TextStyle(
                  fontSize: AppTheme.fontSumbu,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                cell.text,
                style: TextStyle(
                  fontSize: AppTheme.fontIsiKecil,
                  fontWeight: FontWeight.w700,
                  color: kosong
                      ? AppTheme.textMuted
                      : AppTheme.textColor(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
