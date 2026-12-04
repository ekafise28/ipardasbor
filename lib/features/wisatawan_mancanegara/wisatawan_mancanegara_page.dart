// Dashboard Operasional Wisatawan Mancanegara (padanan operasional-wisman
// di web). Kerangka halamannya ada di OperationalDashboardPage.

import 'package:flutter/material.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/wisatawan_mancanegara/models/wisman_dashboard_data.dart';
import 'package:ipardasbor/features/wisatawan_mancanegara/widgets/wisman_charts.dart';
import 'package:ipardasbor/features/wisatawan_mancanegara/widgets/wisman_kpi_cards.dart';
import 'package:ipardasbor/shared/dashboard/field_filter.dart';
import 'package:ipardasbor/shared/dashboard/operational_dashboard_controller.dart';
import 'package:ipardasbor/shared/dashboard/operational_dashboard_page.dart';

class WisatawanMancanegaraPage extends StatelessWidget {
  const WisatawanMancanegaraPage({super.key});

  static final OperationalDashboardSpec<WismanDashboardData> _spec =
      OperationalDashboardSpec<WismanDashboardData>(
        title: 'Wisatawan Mancanegara',
        heroTitle: 'Kunjungan Wisatawan Mancanegara berdasar pintu masuk',
        heroDescription:
            'Monitoring tren, pertumbuhan, dan distribusi kunjungan '
            'berdasarkan pintu masuk.',
        filtersEndpoint: ApiEndpoints.dashboardWismanFilters,
        dataEndpoint: ApiEndpoints.dashboardWismanData,
        fields: const <FilterField>[
          FilterField('tahun', 'Tahun'),
          FilterField.bulan(),
          FilterField('provinsi', 'Provinsi/Lokasi'),
          FilterField('pintu_masuk', 'Jenis Pintu'),
          FilterField('nama_pintu', 'Nama Pintu', fullWidth: true),
        ],
        parse: WismanDashboardData.fromJson,
        statusOf: (WismanDashboardData d) => 'Diperbarui ${d.updatedAt}',
      );

  @override
  Widget build(BuildContext context) {
    return OperationalDashboardPage<WismanDashboardData>(
      spec: _spec,
      kpiBuilder: (WismanDashboardData? d) => WismanKpiCards(summary: d?.summary),
      chartsBuilder: (WismanDashboardData? d, bool loading) =>
          WismanChartSection(data: d, loading: loading),
    );
  }
}