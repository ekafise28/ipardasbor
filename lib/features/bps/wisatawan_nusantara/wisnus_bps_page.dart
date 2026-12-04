import 'package:flutter/material.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/bps/shared/widgets/wisatawan_trend_chart.dart';
import 'package:ipardasbor/features/bps/shared/wisatawan_bulanan.dart'
    show catatanBulanTerakhir;
import 'package:ipardasbor/features/bps/wisatawan_nusantara/models/wisnus_bps_data.dart';
import 'package:ipardasbor/features/bps/wisatawan_nusantara/widgets/wisnus_bps_card.dart';
import 'package:ipardasbor/shared/report/paged_report_page.dart';
import 'package:ipardasbor/shared/report/paged_report_service.dart';
import 'package:ipardasbor/shared/report/tahun_provinsi_filter.dart';

/// Wisatawan Nusantara (padanan web /wisnus, menu BPS): grafik garis per
/// bulan, lalu rekap per provinsi dan tahun.
/// Default: tahun terbaru, semua provinsi.
class WisnusBpsPage extends StatelessWidget {
  const WisnusBpsPage({super.key});

  static final PagedReportService<WisnusBpsResult> _service =
      PagedReportService<WisnusBpsResult>(
        endpoint: ApiEndpoints.wisnusBps,
        filtersEndpoint: ApiEndpoints.wisnusBpsFilters,
        parse: WisnusBpsResult.fromJson,
      );

  /// Catatan di bawah legenda grafik: bulan terakhir yang punya data, dan
  /// alasan INDONESIA tidak digambar bila ada provinsi lain.
  static String? _catatanGrafik(WisnusBpsResult h) {
    final String? bulan = catatanBulanTerakhir(h.bulanTerakhir);
    final List<String> bagian = <String>[
      if (h.nasionalTidakIkut)
        'Angka INDONESIA tidak ikut grafik karena jauh lebih besar dari '
            'provinsi; lihat di rincian.',
      if (bulan != null) 'Data $bulan',
    ];
    return bagian.isEmpty ? null : bagian.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return PagedReportPage<WisnusBpsRow, WisnusBpsResult>(
      title: 'Wisatawan Nusantara',
      subtitle: 'Per provinsi dan bulan',
      filterTitle: 'Filter Wisatawan Nusantara',
      filterSubtitle: 'Tahun dan provinsi',
      sectionTitle: 'Rekap per Provinsi',
      emptyMessage: 'Belum ada data wisatawan nusantara untuk pilihan ini.',
      errorTitle: 'Data wisatawan gagal dimuat',
      emptyReplacesPage: true,
      service: _service,
      items: (WisnusBpsResult r) => r.items,
      pagination: (WisnusBpsResult r) => r.pagination,
      keyOf: (WisnusBpsRow e) => e.kunci,
      headers:
          (
            BuildContext context,
            WisnusBpsResult h,
            TahunProvinsiFilter filter,
          ) => <Widget>[
            TahunTerbaruNote(filter: filter, tahun: h.tahun),
            WisatawanTrendChart(
              title: 'Wisatawan Nusantara per Bulan',
              series: h.series,
              seriesDipotong: h.seriesDipotong,
              totalSeries: h.totalSeries,
              catatan: _catatanGrafik(h),
            ),
          ],
      itemBuilder: (WisnusBpsRow e) =>
          WisnusBpsCard(key: ValueKey<String>(e.kunci), item: e),
    );
  }
}