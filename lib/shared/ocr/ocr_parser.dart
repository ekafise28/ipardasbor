import 'package:ipardasbor/core/constants/kbli_constants.dart';
import 'package:ipardasbor/shared/ocr/ocr_models.dart';

/// Mengubah teks mentah hasil OCR menjadi kandidat NIB/NKU/KBLI.
///
/// Murni logika teks (tanpa kamera/ML Kit), jadi mudah diuji.
/// Urutan kerja per jenis: cari lewat label dulu (baris yang sama atau
/// baris tepat di bawahnya), kalau tidak ada baru cadangan berbasis panjang.
class OcrParser {
  OcrParser._();

  /// Deretan karakter yang "mirip angka". Boleh dipisah spasi/titik/strip.
  static final RegExp _numberRun = RegExp(
    r'(?<![A-Za-z])[0-9OoIlSsBZz|]'
    r'(?:[0-9OoIlSsBZz|]|[ .\-–—_](?=[0-9OoIlSsBZz|]))*'
    r'(?![A-Za-z])',
  );
  static final RegExp _separators = RegExp(r'[ .\-–—_]+');
  static final RegExp _digit = RegExp(r'[0-9]');

  static const Map<String, String> _fixes = {
    'O': '0',
    'o': '0',
    'I': '1',
    'l': '1',
    '|': '1',
    'S': '5',
    's': '5',
    'B': '8',
    'Z': '2',
    'z': '2',
  };

  static const String _c = r'[0-9OoIlSsBZz|]';
  static const String _sep = r'[ .\-–—_]+';
  static final RegExp _nkuGrouped = RegExp(
    '(?<![0-9])($_c{6})$_sep($_c{4})$_sep($_c{4})$_sep($_c{4})$_sep($_c{3})(?![0-9])',
  );

  /// NKU yang tertulis persis berpola 6-4-4-4-3. Sinyal kuat, dipakai
  /// sebagai bobot peringkat saja.
  static Set<String> _groupedNku(List<String> lines) {
    final Set<String> out = {};
    for (final line in lines) {
      for (final m in _nkuGrouped.allMatches(line)) {
        final String joined = [for (int i = 1; i <= 5; i++) m.group(i)!].join();
        if (_looksNumeric(joined)) out.add(_correct(joined));
      }
    }
    return out;
  }

  /// Versi praktis untuk teks satu blok (dipecah per baris).
  static Map<OcrFieldType, List<OcrResult>> parseText(
    String text, {
    Set<OcrFieldType>? targets,
    String bidang = 'akomodasi',
  }) => parse(text.split(RegExp(r'\r?\n')), targets: targets, bidang: bidang);

  /// [targets] kosong/null berarti ketiganya. Hasil selalu memuat kunci
  /// untuk setiap target (daftarnya kosong kalau tidak ditemukan).
  static Map<OcrFieldType, List<OcrResult>> parse(
    List<String> lines, {
    Set<OcrFieldType>? targets,
    String bidang = 'akomodasi',
  }) {
    final Set<OcrFieldType> wanted = (targets == null || targets.isEmpty)
        ? OcrFieldType.values.toSet()
        : targets;
    final List<String> clean = lines
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final Set<String> grouped = _groupedNku(clean);

    // 1) Kandidat lewat label, per jenis.
    final Map<OcrFieldType, List<String>> byLabel = {
      for (final t in wanted) t: _byLabel(t, clean),
    };

    // 2) Satu nilai hanya boleh dimiliki satu jenis. Kalau berebut,
    //    menangkan jenis yang panjang lazimnya cocok.
    final Map<String, OcrFieldType> owners = {};
    for (final t in wanted) {
      for (final v in byLabel[t]!) {
        final OcrFieldType? current = owners[v];
        if (current == null ||
            (v.length == t.expectedLength &&
                v.length != current.expectedLength)) {
          owners[v] = t;
        }
      }
    }
    for (final t in wanted) {
      byLabel[t] = byLabel[t]!.where((v) => owners[v] == t).toList();
    }
    final Set<String> claimed = owners.keys.toSet();

    // 3) Bentuk hasil akhir.
    final Map<OcrFieldType, List<OcrResult>> result = {};
    for (final t in wanted) {
      if (t == OcrFieldType.kbli) {
        result[t] = _kbliResults(clean, byLabel[t]!.toSet(), bidang);
        continue;
      }
      final List<String> labelValues = byLabel[t]!;
      if (labelValues.isNotEmpty) {
        result[t] = _rank(
          t,
          labelValues,
          preferred: grouped,
        ).map((v) => _build(t, v, byLabel: true, bidang: bidang)).toList();
      } else {
        final List<String> fallback = _byFallback(t, clean, claimed);
        result[t] = _rank(
          t,
          fallback,
          preferred: grouped,
        ).map((v) => _build(t, v, byLabel: false, bidang: bidang)).toList();
      }
    }
    return result;
  }

  /// Untuk tombol tempel: buang semua selain angka, TANPA koreksi huruf
  /// (huruf pada teks yang ditempel bukan salah baca OCR).
  static String digitsOnly(String input) =>
      input.split('').where(_digit.hasMatch).join();

  // ---------------------------------------------------------------------

  static List<String> _byLabel(OcrFieldType type, List<String> lines) {
    final RegExp regex = type.labelRegex;
    final List<String> found = [];
    for (int i = 0; i < lines.length; i++) {
      final List<RegExpMatch> matches = regex.allMatches(lines[i]).toList();
      if (matches.isEmpty) continue;

      final String remainder = lines[i].substring(matches.last.end);
      List<String> cands = _accept(
        type,
        _extractCandidates(remainder),
        byLabel: true,
      );
      if (cands.isEmpty && i + 1 < lines.length) {
        cands = _accept(type, _extractCandidates(lines[i + 1]), byLabel: true);
      }
      found.addAll(cands);
    }
    return _dedupe(found);
  }

  static List<String> _byFallback(
    OcrFieldType type,
    List<String> lines,
    Set<String> claimed,
  ) {
    final List<String> found = [];
    for (final line in lines) {
      found.addAll(_accept(type, _extractCandidates(line), byLabel: false));
    }
    return _dedupe(found).where((v) => !claimed.contains(v)).toList();
  }

  /// KBLI: kumpulkan semua angka 5 digit. Kalau ada yang ada di daftar
  /// diizinkan, hanya itu yang dipakai (sisanya dianggap noise seperti kode
  /// pos). Kalau tidak ada tapi ada yang ditemukan lewat label, tetap
  /// ditawarkan dengan peringatan.
  static List<OcrResult> _kbliResults(
    List<String> lines,
    Set<String> labelSet,
    String bidang,
  ) {
    final List<String> all5 = [];
    for (final line in lines) {
      all5.addAll(
        _accept(OcrFieldType.kbli, _extractCandidates(line), byLabel: false),
      );
    }
    final List<String> unique = _dedupe(all5);
    final List<String> allowed = unique
        .where((k) => KbliConstants.isDiizinkan(k, bidang: bidang))
        .toList();

    if (allowed.isNotEmpty) {
      return allowed
          .map(
            (v) => _build(
              OcrFieldType.kbli,
              v,
              byLabel: labelSet.contains(v),
              bidang: bidang,
            ),
          )
          .toList();
    }
    return labelSet
        .map((v) => _build(OcrFieldType.kbli, v, byLabel: true, bidang: bidang))
        .toList();
  }

  static List<String> _accept(
    OcrFieldType type,
    List<String> candidates, {
    required bool byLabel,
  }) => candidates
      .where((c) => type.acceptsLength(c.length, byLabel: byLabel))
      .toList();

  /// Ambil semua kandidat angka dari satu potongan teks. Deretan bersambung
  /// spasi ikut dicoba dalam bentuk gabungan DAN per potongan.
  static List<String> _extractCandidates(String text) {
    final List<String> out = [];
    for (final m in _numberRun.allMatches(text)) {
      final String raw = m.group(0)!;
      final String compact = raw.replaceAll(_separators, '');
      if (_looksNumeric(compact)) out.add(_correct(compact));

      if (compact.length != raw.length) {
        for (final token in raw.split(_separators)) {
          if (token.isNotEmpty && _looksNumeric(token)) {
            out.add(_correct(token));
          }
        }
      }
    }
    return _dedupe(out);
  }

  /// Minimal 4 angka asli dan angka asli minimal separuh karakter, supaya
  /// kata biasa yang kebetulan berisi huruf mirip angka tidak lolos.
  static bool _looksNumeric(String s) {
    final int digits = _digit.allMatches(s).length;
    return digits >= 4 && digits * 2 >= s.length;
  }

  static String _correct(String s) =>
      s.split('').map((c) => _fixes[c] ?? c).join();

  static List<String> _dedupe(List<String> values) => values.toSet().toList();

  static List<String> _rank(
    OcrFieldType type,
    List<String> values, {
    Set<String> preferred = const {},
  }) {
    if (type == OcrFieldType.kbli) return values;
    final entries = values.asMap().entries.toList();
    entries.sort((a, b) {
      final int c = _score(
        type,
        b.value,
        preferred,
      ).compareTo(_score(type, a.value, preferred));
      return c != 0 ? c : a.key.compareTo(b.key);
    });
    return entries.map((e) => e.value).toList();
  }

  static int _score(OcrFieldType type, String v, Set<String> preferred) {
    int s = v.length;
    if (v.length == type.expectedLength) s += 100;
    if (type == OcrFieldType.nku) {
      if (preferred.contains(v)) {
        s += 80;
      } else if (_hasDatePrefix(v)) {
        s += 50; // format lama yyyyMMdd...
      }
    }
    return s;
  }

  /// NKU tampak berawalan yyyyMMdd. Hanya bobot peringkat, bukan syarat.
  static bool _hasDatePrefix(String v) {
    if (v.length < 8) return false;
    final int y = int.parse(v.substring(0, 4));
    final int m = int.parse(v.substring(4, 6));
    final int d = int.parse(v.substring(6, 8));
    return y >= 2000 && y <= 2100 && m >= 1 && m <= 12 && d >= 1 && d <= 31;
  }

  static OcrResult _build(
    OcrFieldType type,
    String value, {
    required bool byLabel,
    String bidang = 'akomodasi',
  }) {
    final List<OcrWarning> warnings = [];
    if (value.length != type.expectedLength) {
      warnings.add(OcrWarning.unusualLength);
    }
    if (type == OcrFieldType.kbli &&
        !KbliConstants.isDiizinkan(value, bidang: bidang)) {
      warnings.add(OcrWarning.notInAllowedList);
    }
    if (!byLabel) warnings.add(OcrWarning.noLabel);

    return OcrResult(
      type: type,
      value: value,
      foundByLabel: byLabel,
      warnings: warnings,
    );
  }
}

/// Mengubah teks satu baris yang di-tap pengguna menjadi kandidat nilai
/// untuk satu jenis field.
///
/// Urutan kerja:
/// 1. Coba [OcrParser.parseText] (label, koreksi huruf mirip angka, aturan
///    panjang) supaya hasilnya konsisten dengan hasil scan otomatis.
/// 2. Kalau parser tidak menemukan apa pun (pola baru), ambil deretan angka
///    terpanjang di baris itu. Peringatan panjang tetap muncul.
///
/// Karena pengguna sendiri yang menunjuk barisnya, hasilnya tidak diberi
/// peringatan "tanpa label".
class OcrLineCleaner {
  OcrLineCleaner._();

  static final RegExp _plainRun = RegExp(r'[0-9](?:[0-9 .\-]*[0-9])?');

  static List<OcrResult> clean(
    String lineText,
    OcrFieldType type, {
    String bidang = 'akomodasi',
  }) {
    final String text = lineText.trim();
    if (text.isEmpty) return const [];

    final List<OcrResult> parsed =
        OcrParser.parseText(text, targets: {type}, bidang: bidang)[type] ??
        const [];
    if (parsed.isNotEmpty) {
      return [
        for (final r in parsed)
          OcrResult(
            type: type,
            value: r.value,
            foundByLabel: true,
            warnings: [
              for (final w in r.warnings)
                if (w != OcrWarning.noLabel) w,
            ],
          ),
      ];
    }

    return _fallback(text, type, bidang);
  }

  /// Apakah baris ini sudah dikenali parser sebagai kandidat [type]?
  /// Dipakai untuk mewarnai kotak hijau.
  static bool isRecognized(
    String lineText,
    OcrFieldType type, {
    String bidang = 'akomodasi',
  }) {
    final String text = lineText.trim();
    if (text.isEmpty) return false;
    final List<OcrResult> parsed =
        OcrParser.parseText(text, targets: {type}, bidang: bidang)[type] ??
        const [];
    return parsed.isNotEmpty;
  }

  /// Ambil deretan angka asli (tanpa koreksi huruf) yang terpanjang.
  static List<OcrResult> _fallback(
    String text,
    OcrFieldType type,
    String bidang,
  ) {
    String best = '';
    for (final m in _plainRun.allMatches(text)) {
      final String digits = OcrParser.digitsOnly(m.group(0)!);
      if (digits.length > best.length) best = digits;
    }
    if (best.length < 4) return const [];

    final List<OcrWarning> warnings = [];
    if (best.length != type.expectedLength) {
      warnings.add(OcrWarning.unusualLength);
    }
    if (type == OcrFieldType.kbli &&
        best.length == 5 &&
        !KbliConstants.isDiizinkan(best, bidang: bidang)) {
      warnings.add(OcrWarning.notInAllowedList);
    }
    return [
      OcrResult(
        type: type,
        value: best,
        foundByLabel: true,
        warnings: warnings,
      ),
    ];
  }
}

/// Membersihkan teks dari clipboard menjadi kandidat nilai satu field.
///
/// Dua jalur:
/// - Teks yang isinya murni angka (boleh dipisah spasi, titik, strip):
///   langsung diambil angkanya, TANPA koreksi huruf, karena teks digital
///   tidak salah baca.
/// - Teks campuran (ada label atau kalimat, atau banyak baris): dicari lewat
///   [OcrParser], jadi label dan aturan panjangnya sama dengan hasil scan.
class OcrPasteCleaner {
  OcrPasteCleaner._();

  static final RegExp _pureNumeric = RegExp(r'^[0-9][0-9 .\-]*$');
  static final RegExp _invisible = RegExp(r'[\u200B\uFEFF]');
  static final RegExp _oddSpaces = RegExp(r'[\u00A0\u2007\u202F]');

  static List<OcrResult> clean(
    String text,
    OcrFieldType type, {
    String bidang = 'akomodasi',
  }) {
    final String t = text
        .replaceAll(_invisible, '')
        .replaceAll(_oddSpaces, ' ')
        .trim();
    if (t.isEmpty) return const [];

    // KBLI yang dipisah spasi/titik bisa berarti beberapa KBLI, jangan
    // digabung jadi satu angka panjang.
    final bool kbliMultiToken =
        type == OcrFieldType.kbli && RegExp(r'[ .\-]').hasMatch(t);

    if (_pureNumeric.hasMatch(t) && !kbliMultiToken) {
      final String v = OcrParser.digitsOnly(t);
      return [
        OcrResult(
          type: type,
          value: v,
          foundByLabel: true,
          warnings: _warnings(type, v, bidang),
        ),
      ];
    }

    return OcrParser.parseText(t, targets: {type}, bidang: bidang)[type] ??
        const [];
  }

  static List<OcrWarning> _warnings(
    OcrFieldType type,
    String v,
    String bidang,
  ) {
    final List<OcrWarning> w = [];
    if (v.length != type.expectedLength) w.add(OcrWarning.unusualLength);
    if (type == OcrFieldType.kbli &&
        v.length == 5 &&
        !KbliConstants.isDiizinkan(v, bidang: bidang)) {
      w.add(OcrWarning.notInAllowedList);
    }
    return w;
  }
}

/// Menentukan nilai OCR mana yang "stabil" di kamera langsung: nilai yang
/// muncul di beberapa frame berturut-turut. Salah baca satu digit biasanya
/// berubah dari frame ke frame, jadi nilai yang bertahan jauh lebih
/// bisa dipercaya daripada satu kali baca.
///
/// Murni logika (tanpa kamera/ML Kit), jadi mudah diuji.
///
/// Setiap nilai dilacak sendiri-sendiri, bukan hanya kandidat teratas,
/// supaya daftar yang urutannya berubah-ubah (misalnya beberapa KBLI)
/// tidak mengacaukan hitungan.
class OcrStabilityTracker {
  OcrStabilityTracker({this.requiredFrames = 3, this.maxMisses = 1});

  /// Berapa kali nilai harus terbaca agar dianggap stabil.
  final int requiredFrames;

  /// Berapa frame berturut-turut nilai boleh hilang sebelum dilupakan.
  /// Satu frame buram tidak boleh langsung mengulang hitungan dari nol.
  final int maxMisses;

  final Map<OcrFieldType, Map<String, _Entry>> _entries = {};

  /// Masukkan hasil parser satu frame. Mengembalikan nilai yang saat ini
  /// stabil per jenis (jenis tanpa nilai stabil tidak disertakan).
  Map<OcrFieldType, List<OcrResult>> update(
    Map<OcrFieldType, List<OcrResult>> frame,
  ) {
    for (final MapEntry<OcrFieldType, List<OcrResult>> e in frame.entries) {
      final Map<String, OcrResult> seen = {for (final r in e.value) r.value: r};
      final Map<String, _Entry> entries = _entries.putIfAbsent(e.key, () => {});

      for (final MapEntry<String, OcrResult> s in seen.entries) {
        final _Entry? existing = entries[s.key];
        if (existing == null) {
          entries[s.key] = _Entry(s.value);
        } else {
          existing.hit(s.value);
        }
      }

      entries.removeWhere((value, entry) {
        if (seen.containsKey(value)) return false;
        entry.misses++;
        return entry.misses > maxMisses;
      });
    }
    return stable;
  }

  /// Nilai stabil saat ini, yang paling sering terbaca lebih dulu.
  Map<OcrFieldType, List<OcrResult>> get stable {
    final Map<OcrFieldType, List<OcrResult>> out = {};
    for (final type in OcrFieldType.values) {
      final Map<String, _Entry>? entries = _entries[type];
      if (entries == null) continue;
      final List<_Entry> ok =
          entries.values.where((e) => e.count >= requiredFrames).toList()
            ..sort((a, b) => b.count.compareTo(a.count));
      if (ok.isNotEmpty) out[type] = [for (final e in ok) e.result];
    }
    return out;
  }

  void reset() => _entries.clear();
}

class _Entry {
  _Entry(this.result);

  OcrResult result;
  int count = 1;
  int misses = 0;

  void hit(OcrResult latest) {
    result = latest;
    count++;
    misses = 0;
  }
}
