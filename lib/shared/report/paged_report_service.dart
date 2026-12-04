import 'package:ipardasbor/core/api/api_client.dart';
import 'package:ipardasbor/shared/report/tahun_provinsi_filter.dart';
import 'package:ipardasbor/shared/utils/json_parse.dart' show asData;
import 'package:ipardasbor/shared/widgets/list_filters.dart'
    show FilterOptions;

/// Akses API laporan BPS berhalaman: satu endpoint data dan satu endpoint
/// opsi filter. [parse] mengubah isi kunci "data" menjadi hasil halaman.
/// Melempar ApiException; tangkap di UI.
class PagedReportService<R> {
  PagedReportService({
    required this.endpoint,
    required this.filtersEndpoint,
    required this.parse,
    ApiClient? apiClient,
  }) : _api = apiClient ?? ApiClient.shared;

  final String endpoint;
  final String filtersEndpoint;
  final R Function(Map<String, dynamic> json) parse;
  final ApiClient _api;

  Future<R> fetch({required TahunProvinsiFilter filter, int page = 1}) async {
    final dynamic r = await _api.get(
      endpoint,
      queryParameters: filter.toQueryParameters(page),
    );
    return parse(asData(r));
  }

  Future<FilterOptions> fetchOptions() async {
    final dynamic r = await _api.get(filtersEndpoint);
    return FilterOptions.fromJson(asData(r));
  }
}