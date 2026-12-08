import 'package:ipardasbor/shared/utils/json_parse.dart' show asData;
import 'package:ipardasbor/shared/widgets/list_filters.dart';

import '../../../../../core/api/api_client.dart';
import '../../../../../core/api/api_endpoints.dart';
import '../models/okupansi_hotel_data.dart';
import '../models/okupansi_hotel_filter.dart';

/// Akses API Okupansi Hotel. Melempar ApiException; tangkap di level UI.
class OkupansiHotelService {
  OkupansiHotelService({ApiClient? apiClient})
    : _api = apiClient ?? ApiClient.shared;

  final ApiClient _api;

  Future<OkupansiHotelResult> fetch({
    required OkupansiHotelFilter filter,
    int page = 1,
  }) async {
    final dynamic r = await _api.get(
      ApiEndpoints.okupansiHotel,
      queryParameters: filter.toQueryParameters(page),
    );
    return OkupansiHotelResult.fromJson(asData(r));
  }

  Future<FilterOptions> fetchOptions() async {
    final dynamic r = await _api.get(ApiEndpoints.okupansiHotelFilters);
    return FilterOptions.fromJson(asData(r));
  }
}
