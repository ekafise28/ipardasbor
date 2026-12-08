import 'package:ipardasbor/shared/utils/json_parse.dart' show asData;

import '../../../../../core/api/api_client.dart';
import '../../../../../core/api/api_endpoints.dart';
import '../models/hotel_filter.dart';
import '../models/hotel_item.dart';
import '../models/hotel_page_result.dart';

/// Akses API Data Hotel. Melempar ApiException; tangkap di level UI.
class DataHotelService {
  DataHotelService({ApiClient? apiClient})
    : _api = apiClient ?? ApiClient.shared;

  final ApiClient _api;

  Future<HotelPageResult> fetch({
    required HotelFilter filter,
    int page = 1,
  }) async {
    final dynamic r = await _api.get(
      ApiEndpoints.dataHotel,
      queryParameters: filter.toQueryParameters(page),
    );
    return HotelPageResult.fromJson(asData(r));
  }

  Future<HotelItem> detail(int id) async {
    final dynamic r = await _api.get(ApiEndpoints.dataHotelDetail(id));
    return HotelItem.fromJson(asData(r));
  }

  // ---- CRUD (dipakai Batch 3, hanya tampil untuk Admin) ----

  Future<void> create(Map<String, dynamic> payload) =>
      _api.post(ApiEndpoints.dataHotel, body: payload);

  Future<void> update(int id, Map<String, dynamic> payload) =>
      _api.put(ApiEndpoints.dataHotelDetail(id), body: payload);

  Future<void> remove(int id) => _api.delete(ApiEndpoints.dataHotelDetail(id));
}
