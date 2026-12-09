import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.minVersionCode,
    required this.apkUrl,
    required this.sha256,
    required this.notes,
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    int angka(String kunci) => int.tryParse('${json[kunci]}') ?? 0;
    String teks(String kunci) => '${json[kunci] ?? ''}'.trim();

    return AppUpdateInfo(
      versionName: teks('version_name'),
      versionCode: angka('version_code'),
      minVersionCode: angka('min_version_code'),
      apkUrl: teks('apk_url'),
      sha256: teks('sha256').toLowerCase(),
      notes: teks('notes'),
    );
  }

  final String versionName;
  final int versionCode;
  final int minVersionCode; // dipakai nanti untuk update paksa
  final String apkUrl;
  final String sha256;
  final String notes;
}

class AppUpdateException implements Exception {
  const AppUpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Sengaja tidak memakai ApiClient: server update bisa berbeda dari server
/// API, jadi token login tidak boleh ikut terkirim.
class AppUpdateService {
  AppUpdateService._();

  static const MethodChannel _channel = MethodChannel('ipar/update');
  static const Duration _timeout = Duration(seconds: 20);

  /// Mengembalikan info rilis kalau lebih baru, null kalau sudah terbaru.
  static Future<AppUpdateInfo?> cek() async {
    try {
      final Uri uri = Uri.parse(ApiEndpoints.updateUrl).replace(
        queryParameters: <String, String>{
          't': '${DateTime.now().millisecondsSinceEpoch}',
        },
      );
      final http.Response response = await http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw AppUpdateException(
          'Info pembaruan tidak tersedia (${response.statusCode}).',
        );
      }

      final AppUpdateInfo info = AppUpdateInfo.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
      final PackageInfo paket = await PackageInfo.fromPlatform();
      final int terpasang = int.tryParse(paket.buildNumber) ?? 0;

      return info.versionCode > terpasang ? info : null;
    } on AppUpdateException {
      rethrow;
    } on TimeoutException {
      throw const AppUpdateException('Waktu koneksi habis.');
    } on FormatException {
      throw const AppUpdateException('Format latest.json tidak valid.');
    } catch (_) {
      throw const AppUpdateException('Tidak dapat memeriksa pembaruan.');
    }
  }

  /// Mengunduh APK ke cache lalu mencocokkan SHA-256.
  /// [onProgress] bernilai 0..1, atau null kalau ukuran tidak diketahui.
  static Future<File> unduh(
    AppUpdateInfo info, {
    required void Function(double? progress) onProgress,
    required bool Function() dibatalkan,
  }) async {
    final Uri? uri = Uri.tryParse(info.apkUrl);
    if (uri == null || uri.scheme != 'https' || info.sha256.length != 64) {
      throw const AppUpdateException('Data pembaruan di server belum lengkap.');
    }

    final Directory folder = Directory(
      '${(await getTemporaryDirectory()).path}/update',
    );
    // Buang APK lama supaya cache tidak menumpuk.
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    final File file = File('${folder.path}/ipar-${info.versionCode}.apk');

    final http.Client client = http.Client();
    IOSink? sink;
    bool berhasil = false;

    try {
      final http.StreamedResponse response = await client
          .send(http.Request('GET', uri))
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw AppUpdateException('Unduhan gagal (${response.statusCode}).');
      }

      final int total = response.contentLength ?? 0;
      int diterima = 0;
      final hash = Sha256().newHashSink();
      sink = file.openWrite();

      await for (final List<int> bagian in response.stream.timeout(_timeout)) {
        if (dibatalkan()) {
          throw const AppUpdateException('Unduhan dibatalkan.');
        }
        sink.add(bagian);
        hash.add(bagian);
        diterima += bagian.length;
        onProgress(total > 0 ? diterima / total : null);
      }

      await sink.flush();
      hash.close();

      final String hasil = (await hash.hash()).bytes
          .map((int b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      if (hasil != info.sha256) {
        throw const AppUpdateException(
          'File unduhan tidak cocok (SHA-256). Silakan coba lagi.',
        );
      }

      berhasil = true;
      return file;
    } on AppUpdateException {
      rethrow;
    } catch (_) {
      throw const AppUpdateException(
        'Unduhan terputus. Periksa koneksi internet.',
      );
    } finally {
      await sink?.close();
      client.close();
      if (!berhasil && await file.exists()) await file.delete();
    }
  }

  static Future<void> pasang(File file) async {
    try {
      await _channel.invokeMethod<void>('pasangApk', file.path);
    } on PlatformException {
      throw const AppUpdateException('Pemasang Android tidak dapat dibuka.');
    }
  }
}
