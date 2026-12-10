import 'dart:async';
import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../storage/secure_storage.dart';
import 'cache_preferences.dart';

class CachedEntry {
  const CachedEntry(this.data, this.savedAt);
  final dynamic data;
  final DateTime savedAt;
}

class ApiCache {
  ApiCache._();
  static final ApiCache instance = ApiCache._();

  static const String table = AppDatabase.apiCacheTable;

  /// Hanya GET dashboard, peta, riwayat, profil, daftar OTA/OSS, Data Proyek,
  /// Data Hotel, Okupansi Hotel, dan BPS. Semua exact (bukan prefix) supaya
  /// endpoint unduhan seperti '/mobile/proyek-data/export' tidak ikut ter-cache.
  static const Set<String> _exact = <String>{
    '/mobile/me',
    '/mobile/dashboard',

    // Dashboard pariwisata (GET)
    '/mobile/dashboard-okupansi/filters',
    '/mobile/dashboard-okupansi/data',
    '/mobile/dashboard-wisman-rekap/filters',
    '/mobile/dashboard-wisman-rekap/data',
    '/mobile/dashboard-operasional/wisman/filters',
    '/mobile/dashboard-operasional/wisman/data',
    '/mobile/dashboard-pariwisata/summary',

    '/mobile/peta-industri',
    '/mobile/oss/riwayat',
    '/mobile/oss/proyek',
    '/mobile/oss/baseline-ota',
    '/mobile/proyek-data',
    '/mobile/proyek-data/filter-options',
    '/mobile/data-hotel',
    '/mobile/okupansi-hotel',
    '/mobile/okupansi-hotel/filters',
    '/mobile/bps/okupansi-bintang',
    '/mobile/bps/okupansi-bintang/filters',
    '/mobile/bps/okupansi-non-bintang',
    '/mobile/bps/okupansi-non-bintang/filters',
    '/mobile/bps/wisman',
    '/mobile/bps/wisman/filters',
    '/mobile/bps/wisnus',
    '/mobile/bps/wisnus/filters',
  };
  static const List<String> _prefix = <String>[
    '/mobile/oss/riwayat/',
    '/mobile/oss/proyek/',
    '/mobile/peta-industri/',
    '/mobile/data-hotel/', // detail per hotel
    '/mobile/wilayah/kabupaten/', // kab/kota di Industri Pariwisata
  ];

  /// POST yang hanya MEMBACA data. Jangan masukkan POST yang menyimpan.
  static const Set<String> _postBaca = <String>{
    '/mobile/dashboard-pariwisata/filter',
  };

  static final AesGcm _aes = AesGcm.with256bits();

  /// null = request ini tidak boleh di-cache.
  String? keyFor(String endpoint, Uri uri) {
    if (!CachePreferences.instance.enabled) return null;

    final bool boleh =
        _exact.contains(endpoint) || _prefix.any(endpoint.startsWith);
    if (!boleh) return null;

    // Data ekspor (perusahaan maupun rekap) tidak di-cache: besar dan sekali pakai.
    if (endpoint.endsWith('/ekspor') || endpoint.endsWith('/export')) {
      return null;
    }

    // Mode "Dekat saya": koordinat berubah tiap saat, cache-nya tidak berguna.
    if (uri.queryParameters.containsKey('lat')) return null;

    final List<MapEntry<String, String>> params =
        uri.queryParameters.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
    return '$endpoint?${params.map((e) => '${e.key}=${e.value}').join('&')}';
  }

  /// Seperti [keyFor], untuk POST: isi body ikut menjadi kunci.
  String? keyForPost(String endpoint, Map<String, dynamic>? body) {
    if (!CachePreferences.instance.enabled) return null;
    if (!_postBaca.contains(endpoint)) return null;
    return 'POST $endpoint ${jsonEncode(_urutkan(body))}';
  }

  /// Mengurutkan key dan isi list supaya urutan memilih filter tidak
  /// menghasilkan kunci yang berbeda.
  static dynamic _urutkan(dynamic nilai) {
    if (nilai is Map) {
      final List<String> keys = nilai.keys.cast<String>().toList()..sort();
      return <String, dynamic>{
        for (final String k in keys) k: _urutkan(nilai[k]),
      };
    }
    if (nilai is Iterable) {
      return nilai.map(_urutkan).toList()
        ..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
    }
    return nilai;
  }

  String _batasKedaluwarsa() => DateTime.now()
      .toUtc()
      .subtract(Duration(days: CachePreferences.instance.maxDays))
      .toIso8601String();

  Future<String> _kunciDb(String key) async {
    final Hash h = await Sha256().hash(utf8.encode(key));
    return h.bytes.map((int b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<bool> has(String key) async {
    try {
      final String? uid = await AppDatabase.currentUserId();
      if (uid == null) return false;
      final Database db = await AppDatabase.instance.database;
      final String kunciDb = await _kunciDb(key);
      final List<Map<String, Object?>> rows = await db.query(
        table,
        columns: <String>['cache_key'],
        where: 'user_id = ? AND cache_key = ? AND saved_at >= ?',
        whereArgs: <Object?>[uid, kunciDb, _batasKedaluwarsa()],
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<CachedEntry?> read(String key) async {
    final String? uid = await AppDatabase.currentUserId();
    if (uid == null) return null;
    final String kunciDb = await _kunciDb(key);

    try {
      final Database db = await AppDatabase.instance.database;
      final List<Map<String, Object?>> rows = await db.query(
        table,
        where: 'user_id = ? AND cache_key = ? AND saved_at >= ?',
        whereArgs: <Object?>[uid, kunciDb, _batasKedaluwarsa()],
        limit: 1,
      );
      if (rows.isEmpty) return null;

      final Map<String, Object?> row = rows.first;
      final List<int> plain = await _decrypt(
        uid,
        key,
        row['data'] as Uint8List,
      );
      final dynamic data = jsonDecode(utf8.decode(gzip.decode(plain)));

      unawaited(
        db.update(
          table,
          <String, Object?>{
            'last_access': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'user_id = ? AND cache_key = ?',
          whereArgs: <Object?>[uid, kunciDb],
        ),
      );

      return CachedEntry(
        data,
        DateTime.parse(row['saved_at'] as String).toLocal(),
      );
    } catch (_) {
      // Rusak atau tidak bisa didekripsi: buang barisnya.
      try {
        final Database db = await AppDatabase.instance.database;
        await db.delete(
          table,
          where: 'user_id = ? AND cache_key = ?',
          whereArgs: <Object?>[uid, kunciDb],
        );
      } catch (_) {}
      return null;
    }
  }

  Future<void> put(String key, dynamic data) async {
    if (data == null) return;
    try {
      final String? uid = await AppDatabase.currentUserId();
      if (uid == null) return;
      final String kunciDb = await _kunciDb(key);
      final List<int> compressed = gzip.encode(utf8.encode(jsonEncode(data)));
      final Uint8List blob = await _encrypt(uid, key, compressed);
      final String now = DateTime.now().toUtc().toIso8601String();

      final Database db = await AppDatabase.instance.database;
      await db.insert(table, <String, Object?>{
        'user_id': uid,
        'cache_key': kunciDb,
        'data': blob,
        'size_bytes': blob.length,
        'saved_at': now,
        'last_access': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await _pangkasKeBatas(db, uid);
    } catch (_) {
      // Cache bersifat bonus: gagal menyimpan tidak boleh mengganggu aplikasi.
    }
  }

  Future<void> _pangkasKeBatas(Database db, String uid) async {
    final int batas = CachePreferences.instance.maxBytes;
    final List<Map<String, Object?>> rows = await db.query(
      table,
      columns: <String>['cache_key', 'size_bytes'],
      where: 'user_id = ?',
      whereArgs: <Object?>[uid],
      orderBy: 'last_access ASC',
    );

    int total = rows.fold<int>(0, (int s, r) => s + (r['size_bytes'] as int));
    for (final Map<String, Object?> r in rows) {
      if (total <= batas) break;
      await db.delete(
        table,
        where: 'user_id = ? AND cache_key = ?',
        whereArgs: <Object?>[uid, r['cache_key']],
      );
      total -= r['size_bytes'] as int;
    }
  }

  /// Membuang cache yang sudah lewat batas "simpan data selama" (maxDays),
  /// untuk SEMUA akun di perangkat ini, bukan hanya akun yang sedang login.
  /// Dipanggil sekali saat aplikasi dibuka. Pembacaan cache juga menyaring
  /// baris kedaluwarsa, jadi fungsi ini hanya membebaskan ruang.
  Future<void> pruneExpired() async {
    try {
      final Database db = await AppDatabase.instance.database;
      await db.delete(
        table,
        where: 'saved_at < ?',
        whereArgs: <Object?>[_batasKedaluwarsa()],
      );
    } catch (_) {}
  }

  /// Total ukuran cache (byte, setelah dikompres dan dienkripsi) milik akun
  /// yang sedang login. Dipakai halaman Data Offline; 0 kalau tidak ada sesi.
  Future<int> usageBytes() async {
    final String? uid = await AppDatabase.currentUserId();
    if (uid == null) return 0;
    final Database db = await AppDatabase.instance.database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT COALESCE(SUM(size_bytes), 0) AS total FROM $table WHERE user_id = ?',
      <Object?>[uid],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  /// Hapus cache akun yang sedang login.
  Future<void> clearForCurrentUser() async {
    final String? uid = await AppDatabase.currentUserId();
    if (uid == null) return;
    final Database db = await AppDatabase.instance.database;
    await db.delete(table, where: 'user_id = ?', whereArgs: <Object?>[uid]);
  }

  // AAD mengikat isi ke akun dan kunci request, jadi baris yang ditukar atau
  // disalin ke akun lain gagal didekripsi.
  Future<Uint8List> _encrypt(String uid, String key, List<int> plain) async {
    final SecretKey secret = SecretKey(
      await SecureStorage.getOrCreateCacheKey(uid),
    );
    final SecretBox box = await _aes.encrypt(
      plain,
      secretKey: secret,
      aad: utf8.encode('$uid|$key'),
    );
    return Uint8List.fromList(box.concatenation());
  }

  Future<List<int>> _decrypt(String uid, String key, Uint8List blob) async {
    final SecretKey secret = SecretKey(
      await SecureStorage.getOrCreateCacheKey(uid),
    );
    final SecretBox box = SecretBox.fromConcatenation(
      blob,
      nonceLength: 12,
      macLength: 16,
    );
    return _aes.decrypt(box, secretKey: secret, aad: utf8.encode('$uid|$key'));
  }
}
