import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/core/storage/secure_storage.dart';

/// Header token untuk memuat foto dari endpoint API (Image.network).
class FotoAuth {
  FotoAuth._();

  /// Token login saat ini, atau null kalau tidak ada.
  static Future<String?> token() async {
    final String bersih = ((await SecureStorage.getAccessToken()) ?? '').trim();
    return bersih.isEmpty ? null : bersih;
  }

  /// Header Authorization hanya untuk URL di host API sendiri. URL ke domain
  /// lain tidak menerima token.
  static Map<String, String>? header(String url, String? token) {
    if (token == null) return null;

    final Uri? target = Uri.tryParse(url);
    final Uri? api = Uri.tryParse(ApiEndpoints.baseUrl);

    if (target == null ||
        api == null ||
        target.scheme != 'https' ||
        target.host.isEmpty ||
        target.host != api.host) {
      return null;
    }

    return <String, String>{'Authorization': 'Bearer $token'};
  }
}
