import 'package:ipardasbor/core/api/api_client.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/models/industri_dashboard_data.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/models/industri_filter.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/models/industri_option.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/models/industri_ranking.dart';
import 'package:ipardasbor/shared/utils/json_parse.dart';

class IndustriPariwisataService {
  IndustriPariwisataService(this._api);

  final ApiClient _api;

  /// Pilihan filter (tahun, provinsi, KBLI).
  /// GET /summary?section=filters
  Future<IndustriFilterOptions> fetchFilterOptions() async {
    final dynamic json = await _api.get(
      ApiEndpoints.dashboardPariwisataSummary,
      queryParameters: <String, dynamic>{'section': 'filters'},
    );
    return IndustriFilterOptions.fromJson(asMap(asMap(json)['filters']));
  }

  /// 3 kartu KPI + 4 grafik, sesuai filter.
  /// POST /filter (filter dikirim sebagai JSON body).
  Future<IndustriDashboardData> fetchDashboard(IndustriFilter filter) async {
    final dynamic json = await _api.post(
      ApiEndpoints.dashboardPariwisataFilter,
      body: filter.toJson(),
    );
    return IndustriDashboardData.fromJson(asMap(json));
  }

  /// Satu tabel peringkat Top 20.
  /// GET `/summary?section=<pariwisata|kbli|provinsi|kota>&tahun[0]=...`
  Future<List<IndustriRankingRow>> fetchRanking(
    IndustriRankingSection section,
    IndustriFilter filter,
  ) async {
    final dynamic json = await _api.get(
      ApiEndpoints.dashboardPariwisataSummary,
      queryParameters: <String, dynamic>{
        ...filter.toQueryParams(),
        'section': section.key,
      },
    );

    return asMapList(asMap(json)[section.key])
        .map(
          (Map<String, dynamic> row) =>
              IndustriRankingRow.fromJson(section, row),
        )
        .toList();
  }

  /// Daftar kabupaten/kota milik satu provinsi.
  Future<List<IndustriOption>> fetchKota(String provinsiId) async {
    final dynamic json = await _api.get(
      ApiEndpoints.dashboardPariwisataKota(provinsiId),
    );

    // Server bisa membalas langsung berupa list, atau dibungkus {"data": [...]}.
    final dynamic rows = json is List ? json : asMap(json)['data'];

    return asMapList(
      rows,
    ).map(IndustriOption.kotaFromJson).whereType<IndustriOption>().toList();
  }
}
