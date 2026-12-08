import 'package:flutter/foundation.dart';
import 'package:ipardasbor/shared/region/region_data.dart';

class RegionOption {
  const RegionOption({required this.id, required this.name});

  final int id;
  final String name;

  factory RegionOption.fromJson(Map<String, dynamic> json) => RegionOption(
    id: int.parse(json['id'].toString()),
    name: json['nama']?.toString() ?? '-',
  );
}

class RegionService {
  RegionService({WilayahLocalDatabase? database, WilayahAksesService? akses})
    : _database = database ?? WilayahLocalDatabase.instance,
      _akses = akses ?? WilayahAksesService.instance;

  final WilayahLocalDatabase _database;
  final WilayahAksesService _akses;

  Future<List<RegionOption>> provinces() async {
    final List<RegionOption> semua = await _database.provinces();
    final akses = await _akses.current();
    return akses == null ? semua : akses.filterProvinsi(semua);
  }

  Future<List<RegionOption>> regencies(int provinceId) async {
    final List<RegionOption> semua = await _database.regencies(provinceId);
    final akses = await _akses.current();
    return akses == null ? semua : akses.filterKabupaten(provinceId, semua);
  }

  Future<List<RegionOption>> districts(int regencyId) =>
      _database.districts(regencyId);

  Future<List<RegionOption>> villages(int districtId) =>
      _database.villages(districtId);
}

/// Daftar kecamatan dan kelurahan yang bergantung pada pilihan induknya.
/// Memanggil [muatKecamatan] mengosongkan kelurahan juga; memanggil dengan
/// null mengosongkan keduanya. Respons yang terlambat diabaikan.
class RegionCascade extends ChangeNotifier {
  RegionCascade(this._service);

  final RegionService _service;

  List<RegionOption> kecamatan = <RegionOption>[];
  List<RegionOption> kelurahan = <RegionOption>[];
  bool loadingKecamatan = false;
  bool loadingKelurahan = false;

  int? _kabupatenId;
  int? _kecamatanId;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> muatKecamatan(int? kabupatenId) async {
    _kabupatenId = kabupatenId;
    _kecamatanId = null;
    kecamatan = <RegionOption>[];
    kelurahan = <RegionOption>[];
    loadingKelurahan = false;
    loadingKecamatan = kabupatenId != null;
    _notify();
    if (kabupatenId == null) return;

    List<RegionOption> hasil = <RegionOption>[];
    try {
      hasil = await _service.districts(kabupatenId);
    } catch (_) {}
    if (_disposed || _kabupatenId != kabupatenId) return;

    kecamatan = hasil;
    loadingKecamatan = false;
    _notify();
  }

  Future<void> muatKelurahan(int? kecamatanId) async {
    _kecamatanId = kecamatanId;
    kelurahan = <RegionOption>[];
    loadingKelurahan = kecamatanId != null;
    _notify();
    if (kecamatanId == null) return;

    List<RegionOption> hasil = <RegionOption>[];
    try {
      hasil = await _service.villages(kecamatanId);
    } catch (_) {}
    if (_disposed || _kecamatanId != kecamatanId) return;

    kelurahan = hasil;
    loadingKelurahan = false;
    _notify();
  }
}
