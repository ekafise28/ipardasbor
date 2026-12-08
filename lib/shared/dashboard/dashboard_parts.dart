import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';

/// Kartu judul di atas dashboard (padanan "hero" di web): judul, keterangan,
/// dan baris status data dengan titik hijau.
class DashboardHero extends StatelessWidget {
  const DashboardHero({
    super.key,
    required this.title,
    required this.description,
    required this.status,
  });

  final String title;
  final String description;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: AppTheme.fontJudulKartu,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: AppTheme.fontIsiKecil,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.hijauMint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: AppTheme.fontIsiKecil,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Merah muda untuk nilai turun di atas latar gradien.
const Color _negatifDiGradien = Color(0xFFFFC9C9);

/// Kartu KPI berlatar gradien: ikon di kiri, label kapital, nilai besar,
/// dan keterangan. Susun beberapa kartu dengan [KpiGrid].
class GradientKpiCard extends StatelessWidget {
  const GradientKpiCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.colors,
    this.compactValue = false,
    this.negative = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final List<Color> colors;

  /// true = nilai lebih kecil dan boleh dua baris (nama negara/pintu).
  final bool compactValue;

  /// true = nilai berwarna merah muda (penurunan).
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final Text nilai = Text(
      value,
      maxLines: compactValue ? 2 : 1,
      overflow: compactValue ? TextOverflow.ellipsis : null,
      style: TextStyle(
        color: negative ? _negatifDiGradien : Colors.white,
        fontSize: compactValue ? 16 : 24,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
    );

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: AppTheme.fontKeterangan,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 5),
                compactValue
                    ? nilai
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: nilai,
                      ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.80),
                    fontSize: AppTheme.fontKeterangan,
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

/// Menyusun kartu KPI: bertumpuk di HP, sejajar di layar lebar (>= 700).
/// Sampai 3 kartu sejajar satu baris; lebih dari itu 2 kolom (mis. 2x2).
/// Dipakai juga oleh KpiSkeleton, jadi bentuk loading selalu sama.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.children});

  final List<Widget> children;

  static const double _lebarLayarLebar = 700;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final int kolom = c.maxWidth >= _lebarLayarLebar
            ? (children.length <= 3 ? children.length : 2)
            : 1;

        final List<Widget> baris = <Widget>[
          for (int i = 0; i < children.length; i += kolom)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (
                    int j = i;
                    j < math.min(i + kolom, children.length);
                    j++
                  ) ...<Widget>[
                    if (j > i) const SizedBox(width: 12),
                    Expanded(child: children[j]),
                  ],
                ],
              ),
            ),
        ];

        return Column(
          children: <Widget>[
            for (int i = 0; i < baris.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              baris[i],
            ],
          ],
        );
      },
    );
  }
}
