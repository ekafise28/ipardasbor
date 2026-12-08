// Pengubah nilai JSON (bisa int, double, String, atau null) menjadi tipe
// yang aman. Dipakai semua model; jangan menulis helper `_asInt`, `_str`,
// `_map`, dan sejenisnya di file lain.

/// Gagal atau null -> 0.
int asInt(dynamic v) => asIntOrNull(v) ?? 0;

/// Gagal atau null -> null. Desimal dipotong (12.7 -> 12).
int? asIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString().trim());
}

/// Gagal atau null -> 0.
double asDouble(dynamic v) => asDoubleOrNull(v) ?? 0;

/// Gagal atau null -> null.
double? asDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().trim());
}

/// Teks yang sudah dipangkas. Null atau kosong -> [fallback].
String asString(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  final String s = v.toString().trim();
  return s.isEmpty ? fallback : s;
}

/// Seperti [asString], tetapi null atau kosong tetap null.
String? asStringOrNull(dynamic v) {
  final String s = asString(v);
  return s.isEmpty ? null : s;
}

/// Selain List -> daftar kosong.
List<dynamic> asList(dynamic v) => v is List ? v : const <dynamic>[];

/// Map dari JSON (Map jenis apa pun diterima); selain Map -> map kosong.
Map<String, dynamic> asMap(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) {
    return v.map((dynamic k, dynamic e) => MapEntry<String, dynamic>('$k', e));
  }
  return <String, dynamic>{};
}

/// Daftar Map dari JSON; elemen yang bukan Map dibuang.
List<Map<String, dynamic>> asMapList(dynamic v) => v is List
    ? <Map<String, dynamic>>[
        for (final dynamic e in v)
          if (e is Map) asMap(e),
      ]
    : <Map<String, dynamic>>[];

/// Elemen null dibuang; sisanya diubah menjadi String.
List<String> asStringList(dynamic v) => v is List
    ? <String>[
        for (final dynamic e in v)
          if (e != null) '$e',
      ]
    : <String>[];

/// Elemen yang tidak bisa diubah menjadi bilangan dibuang.
List<int> asIntList(dynamic v) =>
    v is List ? v.map(asIntOrNull).whereType<int>().toList() : <int>[];

/// Isi kunci "data" dari respons API standar `{"data": {...}}`.
Map<String, dynamic> asData(dynamic response) => asMap(asMap(response)['data']);

/// Mengubah daftar pilihan menjadi parameter query berindeks yang dibaca
/// Laravel sebagai array: `tahun[0]=2025&tahun[1]=2026`.
///
/// ApiClient.get hanya menerima satu nilai per kunci, jadi List tidak boleh
/// dikirim langsung (hasilnya teks "[2025, 2026]" yang tidak terbaca).
Map<String, String> indexedQuery(Map<String, List<String>> fields) {
  return <String, String>{
    for (final MapEntry<String, List<String>> f in fields.entries)
      for (int i = 0; i < f.value.length; i++) '${f.key}[$i]': f.value[i],
  };
}
