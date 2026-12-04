import 'package:ipardasbor/shared/utils/json_parse.dart';

/// Blok `pagination` dari respons daftar berhalaman di API. Dipakai semua
/// fitur (hotel, okupansi, BPS), bukan milik satu fitur.
class PaginationInfo {
  const PaginationInfo({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
    required this.hasNextPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;
  final bool hasNextPage;

  factory PaginationInfo.fromJson(Map<String, dynamic> j) => PaginationInfo(
    currentPage: asIntOrNull(j['current_page']) ?? 1,
    perPage: asIntOrNull(j['per_page']) ?? 10,
    total: asInt(j['total']),
    lastPage: asIntOrNull(j['last_page']) ?? 1,
    hasNextPage: j['has_next_page'] == true,
  );
}