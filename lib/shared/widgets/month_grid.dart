import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart'
    show bulanSingkat, formatNumber, formatPersen, formatRingkas;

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
            MonthCell(
              text: '-',
              semantik: '${bulanSingkat[i]}: belum ada data',
            )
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