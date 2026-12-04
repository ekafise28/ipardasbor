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
