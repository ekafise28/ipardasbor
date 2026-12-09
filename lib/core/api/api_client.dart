import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:ipardasbor/app/app_navigator.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/core/api/api_exception.dart';
import 'package:ipardasbor/core/cache/api_cache.dart';
import 'package:ipardasbor/core/cache/cache_status.dart';
import 'package:ipardasbor/core/storage/secure_storage.dart';

class ApiClient {
  ApiClient({http.Client? client})
    : _client = client ?? http.Client(),
      _isShared = false;

  ApiClient._bersama() : _client = http.Client(), _isShared = true;

  /// Satu klien untuk seluruh aplikasi: koneksi dipakai ulang (hemat
  /// handshake TLS) dan tidak ada lagi klien yang lupa ditutup. Tidak perlu
  /// di-close; [close] pada instance ini sengaja tidak melakukan apa-apa.
  static final ApiClient shared = ApiClient._bersama();

  final http.Client _client;
  final bool _isShared;

  static const Duration _timeout = Duration(seconds: 30);

  static const Duration _timeoutDenganCache = Duration(seconds: 8);

  // Menunggu server mulai mengirim (query bisa berat). Isi unduhan sendiri
  // tidak dibatasi waktu selama datanya masih mengalir.
  static const Duration _timeoutMulaiUnduh = Duration(seconds: 60);

  static const String _pesanTimeout =
      'Waktu koneksi habis. Silakan periksa koneksi internet.';
  static const String _pesanTerputus =
      'Tidak dapat terhubung ke server. Periksa koneksi internet.';

  /// Menjalankan [aksi] dan menerjemahkan kegagalan jaringan (timeout,
  /// koneksi putus) menjadi [ApiException] berpesan ramah. Error dari server
  /// (401, 422, 5xx, dst) sudah berupa ApiException dari [_processResponse]
  /// dan diteruskan apa adanya.
  Future<T> _guard<T>(
    Future<T> Function() aksi, {
    String pesanTimeout = _pesanTimeout,
  }) async {
    try {
      return await aksi();
    } on TimeoutException {
      throw ApiException(message: pesanTimeout);
    } on http.ClientException {
      throw const ApiException(message: _pesanTerputus);
    }
  }

  /// Mengunduh respons (mis. CSV) langsung ke [file] tanpa memuat semuanya
  /// ke memori. [onProgress] menerima jumlah byte dan jumlah baris yang
  /// sudah diterima. Unduhan berhenti kalau [dibatalkan] mengembalikan true
  /// (file parsial dibuang oleh pemanggil).
  Future<void> downloadToFile(
    String endpoint, {
    required File file,
    Map<String, dynamic>? queryParameters,
    void Function(int byteDiterima, int barisDiterima)? onProgress,
    bool Function()? dibatalkan,
  }) async {
    IOSink? sink;

    try {
      final http.Request request = http.Request(
        'GET',
        _buildUri(endpoint, queryParameters),
      );
      final Map<String, String> headers = await _headers();
      headers['Accept'] = 'text/csv, application/json';
      request.headers.addAll(headers);

      final http.StreamedResponse response = await _client
          .send(request)
          .timeout(_timeoutMulaiUnduh);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        // Pesan error (401, 403, 422, 429, 5xx) diproses seperti request biasa.
        final http.Response penuh = await http.Response.fromStream(response);
        await _processResponse(penuh, handleSessionExpired: true);
        throw ApiException(
          statusCode: response.statusCode,
          message: 'Unduhan gagal.',
        );
      }

      sink = file.openWrite();
      int byte = 0;
      int baris = 0;

      await for (final List<int> bagian in response.stream) {
        if (dibatalkan?.call() == true) break; // menutup koneksi
        sink.add(bagian);
        byte += bagian.length;
        for (final int b in bagian) {
          if (b == 10) baris++;
        }
        onProgress?.call(byte, baris);
      }

      await sink.flush();
    } on TimeoutException {
      throw const ApiException(message: _pesanTimeout);
    } on http.ClientException {
      throw const ApiException(
        message: 'Unduhan terputus. Periksa koneksi internet.',
      );
    } finally {
      await sink?.close();
    }
  }

  Uri _buildUri(String endpoint, [Map<String, dynamic>? queryParameters]) {
    final Uri uri = Uri.parse('${ApiEndpoints.baseUrl}$endpoint');

    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }

    final Map<String, String> parameters = {};

    queryParameters.forEach((String key, dynamic value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        parameters[key] = value.toString();
      }
    });

    return uri.replace(queryParameters: parameters);
  }

  Future<Map<String, String>> _headers({bool useToken = true}) async {
    final Map<String, String> headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (useToken) {
      final String? token = await SecureStorage.getAccessToken();
      // debugPrint('DEBUG token: $token');

      if (token != null && token.trim().isNotEmpty) {
        headers['Authorization'] = 'Bearer ${token.trim()}';
      }
    }

    return headers;
  }

  Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    bool useToken = true,
  }) async {
    final Uri uri = _buildUri(endpoint, queryParameters);

    return _denganCache(
      useToken ? ApiCache.instance.keyFor(endpoint, uri) : null,
      () async => _client.get(uri, headers: await _headers(useToken: useToken)),
      handleSessionExpired: useToken,
    );
  }

  Future<dynamic> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool useToken = true,
  }) async {
    return _denganCache(
      useToken ? ApiCache.instance.keyForPost(endpoint, body) : null,
      () async => _client.post(
        _buildUri(endpoint),
        headers: await _headers(useToken: useToken),
        body: jsonEncode(body ?? <String, dynamic>{}),
      ),
      handleSessionExpired: useToken,
    );
  }

  /// Menjalankan [kirim] dengan cadangan cache. [kunciCache] null = tanpa
  /// cache. Cadangan hanya dipakai saat jaringan gagal, bukan saat server
  /// membalas error.
  Future<dynamic> _denganCache(
    String? kunciCache,
    Future<http.Response> Function() kirim, {
    required bool handleSessionExpired,
  }) async {
    final bool adaCadangan =
        kunciCache != null && await ApiCache.instance.has(kunciCache);

    ApiException gagalJaringan;

    try {
      final http.Response response = await kirim().timeout(
        adaCadangan ? _timeoutDenganCache : _timeout,
      );

      final dynamic data = await _processResponse(
        response,
        handleSessionExpired: handleSessionExpired,
      );

      if (kunciCache != null) {
        CacheStatus.instance.markLive();
        unawaited(ApiCache.instance.put(kunciCache, data));
      }
      return data;
    } on TimeoutException {
      gagalJaringan = const ApiException(message: _pesanTimeout);
    } on http.ClientException {
      gagalJaringan = const ApiException(message: _pesanTerputus);
    }

    if (kunciCache != null) {
      final CachedEntry? cadangan = await ApiCache.instance.read(kunciCache);
      if (cadangan != null) {
        CacheStatus.instance.markFromCache(cadangan.savedAt);
        return cadangan.data;
      }
    }

    throw gagalJaringan;
  }

  Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool useToken = true,
  }) {
    return _guard(() async {
      final http.Response response = await _client
          .put(
            _buildUri(endpoint),
            headers: await _headers(useToken: useToken),
            body: jsonEncode(body ?? <String, dynamic>{}),
          )
          .timeout(_timeout);

      return _processResponse(response, handleSessionExpired: useToken);
    });
  }

  Future<dynamic> delete(String endpoint, {bool useToken = true}) {
    return _guard(() async {
      final http.Response response = await _client
          .delete(
            _buildUri(endpoint),
            headers: await _headers(useToken: useToken),
          )
          .timeout(_timeout);

      return _processResponse(response, handleSessionExpired: useToken);
    });
  }

  Future<dynamic> multipartPost(
    String endpoint, {
    required Map<String, String> fields,
    required List<http.MultipartFile> files,
    bool useToken = true,
  }) {
    return _guard(() async {
      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        _buildUri(endpoint),
      );

      final Map<String, String> headers = await _headers(useToken: useToken);

      // MultipartRequest akan membuat Content-Type beserta boundary sendiri.
      headers.remove('Content-Type');

      request.headers.addAll(headers);
      request.fields.addAll(fields);
      request.files.addAll(files);

      final http.StreamedResponse streamedResponse = await _client
          .send(request)
          .timeout(_timeout);

      final http.Response response = await http.Response.fromStream(
        streamedResponse,
      );

      return _processResponse(response, handleSessionExpired: useToken);
    }, pesanTimeout: 'Waktu unggah habis. Silakan periksa koneksi internet.');
  }

  Future<dynamic> _processResponse(
    http.Response response, {
    required bool handleSessionExpired,
  }) async {
    dynamic responseData;

    if (response.body.trim().isNotEmpty) {
      try {
        responseData = jsonDecode(response.body);
      } on FormatException {
        throw ApiException(
          statusCode: response.statusCode,
          message: 'Respons dari server tidak valid.',
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return responseData;
    }

    String message = 'Terjadi kesalahan pada server.';
    Map<String, dynamic>? errors;

    if (responseData is Map<String, dynamic>) {
      message = responseData['message']?.toString().trim().isNotEmpty == true
          ? responseData['message'].toString()
          : message;

      if (responseData['errors'] is Map) {
        errors = Map<String, dynamic>.from(responseData['errors'] as Map);
      }
    }

    switch (response.statusCode) {
      case 401:
        if (handleSessionExpired) {
          message = 'Sesi login telah berakhir. Silakan masuk kembali.';
          await AppNavigator.handleSessionExpired();
        } else if (message == 'Terjadi kesalahan pada server.') {
          message = 'Login gagal. Periksa kembali akun dan kata sandi.';
        }
        break;

      case 419:
        if (handleSessionExpired) {
          message = 'Sesi login telah kedaluwarsa. Silakan masuk kembali.';
          await AppNavigator.handleSessionExpired();
        } else {
          message = 'Sesi permintaan telah kedaluwarsa. Silakan coba kembali.';
        }
        break;

      case 403:
        message = 'Anda tidak memiliki akses untuk melakukan proses ini.';
        break;

      case 404:
        message = 'Data atau alamat API tidak ditemukan.';
        break;

      case 422:
        message = responseData is Map<String, dynamic>
            ? responseData['message']?.toString() ??
                  'Data yang dikirim belum valid.'
            : 'Data yang dikirim belum valid.';
        break;

      case 500:
        message = 'Terjadi gangguan pada server. Silakan coba kembali.';
        break;

      case 502:
      case 503:
      case 504:
        message = 'Server sedang tidak tersedia. Silakan coba kembali.';
        break;
    }

    throw ApiException(
      statusCode: response.statusCode,
      message: message,
      errors: errors,
    );
  }

  void close() {
    if (_isShared) return;
    _client.close();
  }
}
