import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ipardasbor/core/api/api_client.dart';
import 'package:ipardasbor/core/api/api_endpoints.dart';
import 'package:ipardasbor/shared/region/region.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Wilayah kewenangan akun, sama dengan hasil WilayahAccessService::scope().
class WilayahAkses {
  const WilayahAkses({
    required this.fullAccess,
    required this.provinsiIds,
    required this.kabupatenIds,
  });

  final bool fullAccess;
  final Set<int> provinsiIds;
  final Set<int> kabupatenIds;

  factory WilayahAkses.fromJson(Map<String, dynamic> json) {
    Set<int> ids(dynamic raw) => ((raw as List<dynamic>?) ?? const <dynamic>[])
        .map((dynamic e) => int.tryParse(e.toString()))
        .whereType<int>()
        .toSet();

    return WilayahAkses(
      fullAccess: json['full_access'] == true,
      provinsiIds: ids(json['provinsi_ids']),
      kabupatenIds: ids(json['kabupaten_ids']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'full_access': fullAccess,
    'provinsi_ids': provinsiIds.toList(),
    'kabupaten_ids': kabupatenIds.toList(),
  };

  List<RegionOption> filterProvinsi(List<RegionOption> semua) {
    if (fullAccess) return semua;
    return semua.where((RegionOption o) => provinsiIds.contains(o.id)).toList();
  }

  /// Aturan sama dengan backend: kalau akun dibatasi sampai kabupaten,
  /// hanya kabupaten itu; kalau hanya provinsi, semua kabupaten di provinsi itu.
  List<RegionOption> filterKabupaten(int provinsiId, List<RegionOption> semua) {
    if (fullAccess) return semua;
    if (!provinsiIds.contains(provinsiId)) return const <RegionOption>[];
    if (kabupatenIds.isEmpty) return semua;
    return semua
        .where((RegionOption o) => kabupatenIds.contains(o.id))
        .toList();
  }
}

/// Sumber data wilayah offline yang dibundel bersama aplikasi.
///
/// ID pada database ini sama dengan ID wilayah di Laravel. Database asset
/// disalin ke direktori database aplikasi saat pertama kali digunakan.
class WilayahLocalDatabase {
  WilayahLocalDatabase._();

  static final WilayahLocalDatabase instance = WilayahLocalDatabase._();

  static const String _assetPath = 'assets/database/wilayah_indonesia.db';
  static const String _localFileName = 'wilayah_indonesia.db';

  Database? _database;
  Future<Database>? _openingDatabase;

  Future<Database> get database {
    final Database? opened = _database;
    if (opened != null && opened.isOpen) {
      return Future<Database>.value(opened);
    }

    return _openingDatabase ??= _open().whenComplete(() {
      _openingDatabase = null;
    });
  }

  Future<Database> _open() async {
    final String databasesDirectory = await getDatabasesPath();
    final String databasePath = p.join(databasesDirectory, _localFileName);

    if (!await databaseExists(databasePath)) {
      await Directory(p.dirname(databasePath)).create(recursive: true);

      final ByteData asset = await rootBundle.load(_assetPath);
      final Uint8List bytes = asset.buffer.asUint8List(
        asset.offsetInBytes,
        asset.lengthInBytes,
      );

      // Tulis ke file sementara agar database tidak pernah terbaca setengah jadi.
      final File temporaryFile = File('$databasePath.tmp');
      await temporaryFile.writeAsBytes(bytes, flush: true);
      await temporaryFile.rename(databasePath);
    }

    final Database opened = await openDatabase(
      databasePath,
      readOnly: true,
      singleInstance: true,
    );
    _database = opened;
    return opened;
  }

  Future<List<RegionOption>> provinces() {
    return _queryRegions(table: 'tbl_provinsi', nameColumn: 'nama_provinsi');
  }

  Future<List<RegionOption>> regencies(int provinceId) {
    return _queryRegions(
      table: 'tbl_kabupaten',
      nameColumn: 'nama_kabupaten',
      where: 'propinsi_id = ?',
      whereArgs: <Object>[provinceId],
    );
  }

  Future<List<RegionOption>> districts(int regencyId) {
    return _queryRegions(
      table: 'tbl_kecamatan',
      nameColumn: 'nama_kecamatan',
      where: 'kabupaten_id = ?',
      whereArgs: <Object>[regencyId],
    );
  }

  Future<List<RegionOption>> villages(int districtId) {
    return _queryRegions(
      table: 'tbl_kelurahan',
      nameColumn: 'nama_kelurahan',
      where: 'kecamatan_id = ?',
      whereArgs: <Object>[districtId],
    );
  }

  Future<List<RegionOption>> _queryRegions({
    required String table,
    required String nameColumn,
    String? where,
    List<Object>? whereArgs,
  }) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      table,
      columns: <String>['id', nameColumn],
      where: where,
      whereArgs: whereArgs,
      orderBy: '$nameColumn COLLATE NOCASE ASC',
    );

    return rows
        .map(
          (Map<String, Object?> row) => RegionOption(
            id: row['id'] as int,
            name: row[nameColumn]?.toString() ?? '-',
          ),
        )
        .toList(growable: false);
  }

  Future<String?> provinceName(int id) =>
      _regionName(table: 'tbl_provinsi', nameColumn: 'nama_provinsi', id: id);

  Future<String?> regencyName(int id) =>
      _regionName(table: 'tbl_kabupaten', nameColumn: 'nama_kabupaten', id: id);

  Future<String?> districtName(int id) =>
      _regionName(table: 'tbl_kecamatan', nameColumn: 'nama_kecamatan', id: id);

  Future<String?> villageName(int id) =>
      _regionName(table: 'tbl_kelurahan', nameColumn: 'nama_kelurahan', id: id);

  Future<String?> _regionName({
    required String table,
    required String nameColumn,
    required int id,
  }) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      table,
      columns: <String>[nameColumn],
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return rows.first[nameColumn]?.toString();
  }
}

class WilayahAksesService {
  WilayahAksesService._();

  static final WilayahAksesService instance = WilayahAksesService._();

  static const String _prefsKey = 'wilayah_akses_v1';

  WilayahAkses? _cache;
  bool _loaded = false;

  Future<WilayahAkses?> current() async {
    if (_loaded) return _cache;

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_prefsKey);
      if (raw != null) {
        _cache = WilayahAkses.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {
      _cache = null;
    }

    _loaded = true;
    return _cache;
  }

  Future<void> refresh({ApiClient? apiClient}) async {
    final ApiClient api = apiClient ?? ApiClient.shared;

    try {
      final dynamic response = await api.get(ApiEndpoints.wilayahAkses);

      final Map<String, dynamic> body = response is Map<String, dynamic>
          ? response
          : <String, dynamic>{};
      final Map<String, dynamic>? data = body['data'] as Map<String, dynamic>?;
      if (data == null) return;

      final WilayahAkses akses = WilayahAkses.fromJson(data);
      _cache = akses;
      _loaded = true;

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(akses.toJson()));
    } catch (e, st) {
      debugPrint('[WILAYAH_AKSES] refresh gagal: $e\n$st');
    }
  }

  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }
}
