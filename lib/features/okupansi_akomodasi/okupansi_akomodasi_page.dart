// Dashboard Okupansi Hotel Bintang (padanan dashboard/okupansi.blade.php).
// Kerangka halamannya ada di OperationalDashboardPage.

import 'package:flutter/material.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/okupansi_akomodasi/models/okupansi_dashboard_data.dart';
import 'package:ipardasbor/features/okupansi_akomodasi/widgets/okupansi_charts.dart';
import 'package:ipardasbor/features/okupansi_akomodasi/widgets/okupansi_kpi_cards.dart';
import 'package:ipardasbor/shared/dashboard/field_filter.dart';
import 'package:ipardasbor/shared/dashboard/operational_dashboard_controller.dart';
import 'package:ipardasbor/shared/dashboard/operational_dashboard_page.dart';

class OkupansiAkomodasiPage extends StatelessWidget {
  const OkupansiAkomodasiPage({super.key});

  static final OperationalDashboardSpec<OkupansiDashboardData> _spec =
      OperationalDashboardSpec<OkupansiDashboardData>(
        title: 'Okupansi Akomodasi',
        heroTitle: 'Okupansi Hotel Bintang Nasional',
        heroDescription:
            'Monitoring tingkat penghunian kamar hotel bintang berdasarkan '
            'waktu dan provinsi.',
        filtersEndpoint: ApiEndpoints.dashboardOkupansiFilters,
        dataEndpoint: ApiEndpoints.dashboardOkupansiData,
        fields: const <FilterField>[
          FilterField('tahun', 'Tahun'),
          FilterField.bulan(),
          FilterField('provinsi', 'Provinsi', fullWidth: true),
        ],
        parse: OkupansiDashboardData.fromJson,
        statusOf: (OkupansiDashboardData d) => 'Diperbarui ${d.updatedAt}',
        kpiCount: 4,
      );

  @override
  Widget build(BuildContext context) {
    return OperationalDashboardPage<OkupansiDashboardData>(
      spec: _spec,
      kpiBuilder: (OkupansiDashboardData? d) =>
          OkupansiKpiCards(summary: d?.summary),
      chartsBuilder: (OkupansiDashboardData? d, bool loading) =>
          OkupansiChartSection(data: d, loading: loading),
    );
  }
}