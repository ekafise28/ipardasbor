import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/bps/shared/widgets/wisatawan_trend_chart.dart';
import 'package:ipardasbor/features/bps/wisatawan_mancanegara/models/wisman_bps_data.dart';
import 'package:ipardasbor/features/bps/wisatawan_mancanegara/widgets/wisman_bps_card.dart';
import 'package:ipardasbor/features/bps/wisatawan_mancanegara/widgets/wisman_bps_summary_card.dart';
import 'package:ipardasbor/shared/report/paged_report_page.dart';
import 'package:ipardasbor/shared/report/paged_report_service.dart';
import 'package:ipardasbor/shared/report/tahun_provinsi_filter.dart';

/// Wisatawan Mancanegara (padanan web /wisman, menu BPS): ringkasan, grafik
/// garis per bulan untuk tiap jenis pintu, lalu rincian per nama pintu.
/// Default: tahun terbaru, semua pintu dan provinsi.
class WismanBpsPage extends StatelessWidget {
  const WismanBpsPage({super.key});

  static final PagedReportService<WismanBpsResult> _service =
      PagedReportService<WismanBpsResult>(
        endpoint: ApiEndpoints.wismanBps,
        filtersEndpoint: ApiEndpoints.wismanBpsFilters,
        parse: WismanBpsResult.fromJson,
      );

  @override
  Widget build(BuildContext context) {
    return PagedReportPage<WismanBpsRow, WismanBpsResult>(
      title: 'Wisatawan Mancanegara',
      subtitle: 'Per pintu masuk dan bulan',
      filterTitle: 'Filter Wisatawan Mancanegara',
      filterSubtitle: 'Tahun, pintu masuk, dan provinsi',
      sectionTitle: 'Rincian per Pintu Masuk',
      emptyMessage: 'Belum ada data wisatawan mancanegara untuk pilihan ini.',
      errorTitle: 'Data wisatawan gagal dimuat',
      tampilPintu: true,
      emptyReplacesPage: true,
      service: _service,
      items: (WismanBpsResult r) => r.items,
      pagination: (WismanBpsResult r) => r.pagination,
      keyOf: (WismanBpsRow e) => e.kunci,
      headers:
          (
            BuildContext context,
            WismanBpsResult h,
            TahunProvinsiFilter filter,
          ) => <Widget>[
            WismanBpsSummaryCard(hasil: h, tahunOtomatis: filter.tahun.isEmpty),
            for (final WismanBpsGrup g in h.grup)
              WisatawanTrendChart(
                key: ValueKey<String>('grafik-${g.pintuMasuk}'),
                title: '${g.pintuMasuk} per Bulan',
                icon: AppTheme.ikonPintu(g.pintuMasuk),
                series: g.series,
                seriesDipotong: g.seriesDipotong,
                totalSeries: g.totalSeries,
              ),
          ],
      itemBuilder: (WismanBpsRow e) =>
          WismanBpsCard(key: ValueKey<String>(e.kunci), item: e),
    );
  }
}