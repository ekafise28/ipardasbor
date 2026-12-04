import 'package:flutter/material.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/models/okupansi_non_bintang_data.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/widgets/okupansi_non_bintang_card.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/widgets/okupansi_non_bintang_chart.dart';
import 'package:ipardasbor/shared/report/paged_report_page.dart';
import 'package:ipardasbor/shared/report/paged_report_service.dart';
import 'package:ipardasbor/shared/report/tahun_provinsi_filter.dart';

/// Okupansi Akomodasi Non-Bintang (padanan web /okupansinonbintang).
/// Grafik batang per provinsi dan tahun, lalu rincian berhalaman.
/// Default: tahun terbaru, semua provinsi.
class OkupansiNonBintangPage extends StatelessWidget {
  const OkupansiNonBintangPage({super.key});

  static final PagedReportService<OkupansiNonBintangResult> _service =
      PagedReportService<OkupansiNonBintangResult>(
        endpoint: ApiEndpoints.okupansiNonBintang,
        filtersEndpoint: ApiEndpoints.okupansiNonBintangFilters,
        parse: OkupansiNonBintangResult.fromJson,
      );

  @override
  Widget build(BuildContext context) {
    return PagedReportPage<OkupansiNonBintangRow, OkupansiNonBintangResult>(
      title: 'Okupansi Akomodasi Non-Bintang',
      subtitle: 'Per provinsi dan tahun',
      filterTitle: 'Filter Okupansi',
      filterSubtitle: 'Tahun dan provinsi',
      sectionTitle: 'Rincian Data',
      emptyMessage: 'Belum ada data okupansi untuk pilihan ini.',
      errorTitle: 'Data okupansi gagal dimuat',
      service: _service,
      items: (OkupansiNonBintangResult r) => r.items,
      pagination: (OkupansiNonBintangResult r) => r.pagination,
      keyOf: (OkupansiNonBintangRow e) => e.kunci,
      headers:
          (
            BuildContext context,
            OkupansiNonBintangResult h,
            TahunProvinsiFilter filter,
          ) => <Widget>[
            TahunTerbaruNote(filter: filter, tahun: h.tahun),
            OkupansiNonBintangChartCard(chart: h.chart),
          ],
      itemBuilder: (OkupansiNonBintangRow e) =>
          OkupansiNonBintangCard(key: ValueKey<String>(e.kunci), item: e),
    );
  }
}