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