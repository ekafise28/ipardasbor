import 'package:flutter/material.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/kumpulan_data/bps/akomodasi_bintang/models/okupansi_bintang_data.dart';
import 'package:ipardasbor/features/kumpulan_data/bps/akomodasi_bintang/widgets/okupansi_bintang_card.dart';
import 'package:ipardasbor/shared/charts/widgets/line_chart.dart';
import 'package:ipardasbor/shared/report/paged_report_page.dart';
import 'package:ipardasbor/shared/report/paged_report_data.dart'
    show TahunProvinsiFilter, PagedReportService;

/// Okupansi Akomodasi Bintang (padanan web /okupansi, menu BPS).
/// Grafik garis per bulan, lalu rincian berhalaman.
/// Default: INDONESIA + tahun terbaru (sama dengan web).
class OkupansiBintangPage extends StatelessWidget {
  const OkupansiBintangPage({super.key});

  static const List<String> _provinsiDefault = <String>['INDONESIA'];

  static final PagedReportService<OkupansiBintangResult> _service =
      PagedReportService<OkupansiBintangResult>(
        endpoint: ApiEndpoints.okupansiBintang,
        filtersEndpoint: ApiEndpoints.okupansiBintangFilters,
        parse: OkupansiBintangResult.fromJson,
      );

  @override
  Widget build(BuildContext context) {
    return PagedReportPage<OkupansiBintangRow, OkupansiBintangResult>(
      title: 'Okupansi Akomodasi Bintang',
      subtitle: 'Per provinsi dan bulan',
      filterTitle: 'Filter Okupansi',
      filterSubtitle: 'Tahun dan provinsi',
      sectionTitle: 'Rincian Data Okupansi',
      emptyMessage: 'Belum ada data okupansi untuk pilihan ini.',
      errorTitle: 'Data okupansi gagal dimuat',
      initialFilter: const TahunProvinsiFilter.denganDefault(_provinsiDefault),
      service: _service,
      items: (OkupansiBintangResult r) => r.items,
      pagination: (OkupansiBintangResult r) => r.pagination,
      keyOf: (OkupansiBintangRow e) => e.kunci,
      headers:
          (
            BuildContext context,
            OkupansiBintangResult h,
            TahunProvinsiFilter filter,
          ) => <Widget>[
            TahunTerbaruNote(filter: filter, tahun: h.tahun),
            MonthlyLineCard(
              title: 'Okupansi per Bulan',
              scale: ChartScale.persen,
              emptyMessage: 'Belum ada data okupansi untuk pilihan ini.',
              series: h.series,
              seriesDipotong: h.seriesDipotong,
              totalSeries: h.totalSeries,
            ),
          ],
      itemBuilder: (OkupansiBintangRow e) =>
          OkupansiBintangCard(key: ValueKey<String>(e.kunci), item: e),
    );
  }
}
