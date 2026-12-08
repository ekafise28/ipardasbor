import 'package:ipardasbor/shared/pagination/paginated_list_controller.dart';
import 'package:ipardasbor/shared/utils/json_parse.dart';

import 'hotel_item.dart';

/// Satu batang grafik: jumlah hotel per provinsi.
class HotelChartPoint {
  const HotelChartPoint(this.label, this.value);
  final String label;
  final int value;
}

class HotelPageResult {
  const HotelPageResult({
    required this.items,
    required this.pagination,
    required this.chart,
  });

  final List<HotelItem> items;
  final PaginationInfo pagination;
  final List<HotelChartPoint> chart;

  factory HotelPageResult.fromJson(Map<String, dynamic> j) {
    return HotelPageResult(
      items: asMapList(j['items']).map(HotelItem.fromJson).toList(),
      pagination: PaginationInfo.fromJson(asMap(j['pagination'])),
      chart: asMapList(j['chart'])
          .map(
            (Map<String, dynamic> e) =>
                HotelChartPoint(asString(e['label']), asInt(e['value'])),
          )
          .toList(),
    );
  }
}
