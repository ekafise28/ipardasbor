// Dashboard Profil Pasar Wisatawan Mancanegara (padanan wisman_rekap.blade.php).
// Kerangka halamannya ada di OperationalDashboardPage.

import 'package:flutter/material.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/profil_pasar_wisman/models/rekap_dashboard_data.dart';
import 'package:ipardasbor/features/profil_pasar_wisman/widgets/rekap_charts.dart';
import 'package:ipardasbor/features/profil_pasar_wisman/widgets/rekap_kpi_cards.dart';
import 'package:ipardasbor/shared/dashboard/field_filter.dart';
import 'package:ipardasbor/shared/dashboard/operational_dashboard_controller.dart';
import 'package:ipardasbor/shared/dashboard/operational_dashboard_page.dart';

class ProfilPasarWismanPage extends StatelessWidget {
  const ProfilPasarWismanPage({super.key});

  static final OperationalDashboardSpec<RekapDashboardData> _spec =
      OperationalDashboardSpec<RekapDashboardData>(
        title: 'Profil Pasar Wisatawan Mancanegara',
        subtitle: 'Dashboard Wisman Rekap',
        heroTitle: 'Profil Pasar Wisatawan Mancanegara Berdasar Negara',
        heroDescription:
            'Analisis historis kewarganegaraan dan pintu masuk dari sumber '
            'Wisman Rekap.',
        filterSubtitle: 'Data Visualisasi',
        filtersEndpoint: ApiEndpoints.dashboardRekapFilters,
        dataEndpoint: ApiEndpoints.dashboardRekapData,
        fields: const <FilterField>[
          FilterField('tahun', 'Tahun'),
          FilterField.bulan(),
          FilterField('kewarganegaraan', 'Kewarganegaraan', fullWidth: true),
          FilterField(
            'nama_pintu',
            'Nama Pintu (Kanonik)',
            optionsKey: 'pintu',
            fullWidth: true,
          ),
        ],
        parse: RekapDashboardData.fromJson,
        statusOf: (RekapDashboardData d) =>
            'Sumber: Wisman Rekap · Diperbarui ${d.updatedAt}',
      );

  @override
  Widget build(BuildContext context) {
    return OperationalDashboardPage<RekapDashboardData>(
      spec: _spec,
      kpiBuilder: (RekapDashboardData? d) => RekapKpiCards(summary: d?.summary),
      chartsBuilder: (RekapDashboardData? d, bool loading) =>
          RekapChartSection(data: d, loading: loading),
    );
  }
}