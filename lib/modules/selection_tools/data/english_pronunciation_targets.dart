import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

Map<String, dynamic> _decodeTargets(Uint8List bytes) =>
    jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, dynamic>;

/// English text front-end for the pinned Pronunciada C++ scorer. Templates
/// preserve the upstream lexicon, weak forms, stress and intra-word alternatives.
/// The English connected-speech rules are applied after composing the passage.
class EnglishPronunciationTargets {
  static Future<EnglishPronunciationTargets>? _loading;
  final Map<String, dynamic> _data;
  late final Set<String> _onsets = Set<String>.from(_data['onsets'] as List);
  late final Set<String> _vowels = Set<String>.from(_data['vowels'] as List);
  late final Set<String> _hWeak = Set<String>.from(_data['hWeak'] as List);
  EnglishPronunciationTargets._(this._data);

  static Future<EnglishPronunciationTargets> load() => _loading ??= _load();
  static Future<EnglishPronunciationTargets> _load() async {
    try {
      final bytes = await rootBundle.load(
        'assets/speech/english-targets.json.gz',
      );
      return EnglishPronunciationTargets._(
        await compute(
          _decodeTargets,
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        ),
      );
    } catch (_) {
      _loading = null;
      throw const FormatException(
        'Chưa đọc được dữ liệu phát âm tiếng Anh. Hãy cài lại bản app đầy đủ.',
      );
    }
  }

  static final _tokens = RegExp(
    r"\d+(?:[.,]\d+)*(?:st|nd|rd|th)?|\p{L}+(?:[.'-]\p{L}+)*\.?|[%&\$€£+=@°]",
    unicode: true,
    caseSensitive: false,
  );
  static const _common = -0.6931471805599453;
  static const _medium = -1.3862943611198906;
  static const _low = -2.302585092994046;

  String build(String reference) {
    final text = reference
        .trim()
        .replaceAll(RegExp('[’ʼ`´]'), "'")
        .replaceAll(RegExp('[‐‑]'), '-');
    final tokens = _tokens.allMatches(text).toList();
    if (tokens.isEmpty || tokens.length > 90 || text.length > 1500) {
      throw const FormatException(
        'Chọn đoạn tiếng Anh ngắn, tối đa 90 từ để luyện nói.',
      );
    }
    final words = <Map<String, dynamic>>[];
    final warnings = <String>[];
    for (final token in tokens) {
      final original = token.group(0)!;
      var spelling = original.toLowerCase();
      final templates = _data['words'] as Map;
      if (!templates.containsKey(spelling) && spelling.endsWith('.')) {
        spelling = spelling.substring(0, spelling.length - 1);
      }
      final built = _word(spelling);
      if (built.uncertain) warnings.add('oov:$original');
      words.add({
        'text': original,
        'char_span': [token.start, token.end],
        'syllables': built.syllables,
        'alternatives': <dynamic>[],
        'uncertain': built.uncertain,
        '_spelling': spelling,
      });
    }
    _connected(words);
    for (final word in words) {
      word.remove('_spelling');
    }
    return jsonEncode({
      'format': 'pronunciada-target',
      'version': 1,
      'lang': 'en',
      'text': text,
      'warnings': warnings,
      'words': words,
    });
  }

  ({List<Map<String, dynamic>> syllables, bool uncertain}) _word(
    String spelling,
  ) {
    final record = (_data['words'] as Map)[spelling] as List?;
    if (record != null) {
      final syllables = <Map<String, dynamic>>[];
      for (final index in record[0] as List) {
        final syllable = (_data['syllables'] as List)[index as int] as List;
        syllables.add({
          'text': '',
          'stress': syllable[0],
          'phones': [
            for (final phone in syllable[1] as List)
              Map<String, dynamic>.from(
                jsonDecode(jsonEncode((_data['phones'] as List)[phone as int]))
                    as Map,
              ),
          ],
        });
      }
      return (syllables: syllables, uncertain: record[1] == true);
    }
    // Preserve a compound's real pronunciations, rather than spelling letters.
    if (spelling.contains('-') || spelling.contains("'")) {
      final parts = spelling
          .split(RegExp("[-']"))
          .where((p) => p.isNotEmpty)
          .toList();
      if (parts.length > 1 &&
          parts.every((_data['words'] as Map).containsKey)) {
        return (
          syllables: [for (final part in parts) ..._word(part).syllables],
          uncertain: false,
        );
      }
    }
    if (RegExp(r'^\d').hasMatch(spelling)) {
      final normalized = spelling.replaceAll(',', '');
      final number = int.tryParse(normalized);
      if (number != null && number < 1000000000) {
        return (
          syllables: [
            for (final part in _numberWords(number)) ..._word(part).syllables,
          ],
          uncertain: false,
        );
      }
      // Decimals and unrecognized ordinal forms use an explicitly marked,
      // conservative digit reading. Scores carry the uncertain-word flag.
      const digits = [
        'zero',
        'one',
        'two',
        'three',
        'four',
        'five',
        'six',
        'seven',
        'eight',
        'nine',
      ];
      final readings = <String>[];
      for (final c in normalized.split('')) {
        final d = int.tryParse(c);
        if (d != null) {
          readings.add(digits[d]);
        } else if (c == '.') {
          readings.add('point');
        }
      }
      if (readings.isNotEmpty) {
        return (
          syllables: [for (final part in readings) ..._word(part).syllables],
          uncertain: true,
        );
      }
    }
    return (syllables: _unknown(spelling), uncertain: true);
  }

  List<String> _numberWords(int n) {
    const small = [
      'zero',
      'one',
      'two',
      'three',
      'four',
      'five',
      'six',
      'seven',
      'eight',
      'nine',
      'ten',
      'eleven',
      'twelve',
      'thirteen',
      'fourteen',
      'fifteen',
      'sixteen',
      'seventeen',
      'eighteen',
      'nineteen',
    ];
    const tens = [
      '',
      '',
      'twenty',
      'thirty',
      'forty',
      'fifty',
      'sixty',
      'seventy',
      'eighty',
      'ninety',
    ];
    if (n < 20) return [small[n]];
    if (n < 100) return [tens[n ~/ 10], if (n % 10 != 0) small[n % 10]];
    for (final scale in [
      (1000000, 'million'),
      (1000, 'thousand'),
      (100, 'hundred'),
    ]) {
      if (n >= scale.$1) {
        return [
          ..._numberWords(n ~/ scale.$1),
          scale.$2,
          if (n % scale.$1 != 0) ..._numberWords(n % scale.$1),
        ];
      }
    }
    return [];
  }

  bool _nucleus(String ipa) =>
      ipa.isNotEmpty && (_vowels.contains(ipa[0]) || ipa.contains('̩'));
  String _base(String phone) => phone.replaceFirst(RegExp('[012]\$'), '');

  List<Map<String, dynamic>> _unknown(String spelling) {
    if (!RegExp(r'^[a-z]+$').hasMatch(spelling)) {
      throw FormatException(
        'Chưa có phiên âm chuẩn cho “$spelling”. Chọn riêng một từ tiếng Anh hoặc đoạn khác.',
      );
    }
    final table = _data['lts'] as Map;
    const contexts = [(3, 3), (2, 3), (2, 2), (1, 2), (1, 1), (0, 1), (0, 0)];
    final padded = '^$spelling\$';
    final raw = <String>[];
    for (var i = 1; i < padded.length - 1; i++) {
      for (final context in contexts) {
        final start = (i - context.$1).clamp(0, padded.length);
        final end = (i + 1 + context.$2).clamp(0, padded.length);
        final key =
            '${padded.substring(start, i)}|${padded[i]}|${padded.substring(i + 1, end)}';
        if (table.containsKey(key)) {
          final result = table[key] as String;
          if (result.isNotEmpty) raw.addAll(result.split('_'));
          break;
        }
      }
    }
    if (raw.isEmpty) {
      throw FormatException('Chưa có phiên âm chuẩn cho “$spelling”.');
    }
    final nuclei = [
      for (var i = 0; i < raw.length; i++)
        if (_nucleus(_base(raw[i]))) i,
    ];
    final primaries = nuclei.where((i) => raw[i].endsWith('1')).toList();
    if (nuclei.isNotEmpty && primaries.isEmpty) {
      raw[nuclei.first] = '${_base(raw[nuclei.first])}1';
    }
    for (final i in primaries.skip(1)) {
      raw[i] = '${_base(raw[i])}2';
    }
    final phones = <Map<String, dynamic>>[];
    for (var i = 0; i < raw.length; i++) {
      var ipa = _base(raw[i]);
      final stress = raw[i].length == ipa.length
          ? 0
          : int.parse(raw[i][raw[i].length - 1]);
      if (ipa == 'ʌ') {
        ipa = 'ə';
      } else if (ipa == 'ə˞') {
        ipa = 'ɜ˞';
      } else if (ipa == 'l' &&
          (i == raw.length - 1 || !_nucleus(_base(raw[i + 1])))) {
        ipa = 'l̴';
      }
      phones.add({
        'ipa': ipa,
        'nucleus': _nucleus(ipa),
        'alts': <dynamic>[],
        '_stress': stress,
      });
    }
    var vowelIndices = [
      for (var i = 0; i < phones.length; i++)
        if (phones[i]['nucleus'] == true) i,
    ];
    if (vowelIndices.isEmpty) {
      const classes = [
        'ptkbdgqcɟʔ',
        'fvszʃʒθðxɣçχʁhɸβɕʑʂʐ',
        'mnɲŋɱ',
        'lrɾɹʎɫɭɻʀ',
        'jwɥ',
      ];
      int rank(Map p) {
        final c = (p['ipa'] as String)[0];
        final index = classes.indexWhere((s) => s.contains(c));
        return index < 0 ? 2 : index + 1;
      }

      var best = 0;
      for (var i = 1; i < phones.length; i++) {
        if (rank(phones[i]) > rank(phones[best])) best = i;
      }
      phones[best]['nucleus'] = true;
      vowelIndices = [best];
    }
    final bounds = [0];
    for (var i = 1; i < vowelIndices.length; i++) {
      final a = vowelIndices[i - 1], b = vowelIndices[i];
      var boundary = b;
      for (var k = a + 1; k <= b; k++) {
        final rest = phones.sublist(k, b).map((p) => p['ipa']).join('+');
        if (b - k <= 1 || b - k <= 3 && _onsets.contains(rest)) {
          boundary = k;
          break;
        }
      }
      bounds.add(boundary);
    }
    bounds.add(phones.length);
    final syllables = <Map<String, dynamic>>[];
    for (var i = 0; i < vowelIndices.length; i++) {
      final stress = phones[vowelIndices[i]]['_stress'] as int;
      syllables.add({
        'text': '',
        'stress': stress,
        'phones': phones.sublist(bounds[i], bounds[i + 1]),
      });
      for (var k = bounds[i]; k < bounds[i + 1]; k++) {
        final p = phones[k], ipa = p['ipa'];
        if (ipa == 'l̴') {
          _alt(p, 'l', _common);
        } else if (ipa == 'l') {
          _alt(p, 'l̴', _common);
        } else if (ipa == 'ɜ˞') {
          _alt(p, 'ə˞', _common);
        } else if (ipa == 'ə' && stress != 0) {
          _alt(p, 'ʌ', _medium);
        } else if (ipa == 'ɔ') {
          _alt(p, 'ɑ', _medium);
        }
      }
    }
    if (phones.length >= 3 &&
        phones[phones.length - 2]['ipa'] == 'ə' &&
        ['n', 'l̴', 'l', 'm'].contains(phones.last['ipa']) &&
        phones[phones.length - 3]['nucleus'] != true &&
        syllables.last['stress'] == 0) {
      _alt(phones[phones.length - 2], '', _common);
    }
    if (spelling.endsWith('ing') &&
        phones.length >= 3 &&
        phones.last['ipa'] == 'ŋ' &&
        phones[phones.length - 2]['ipa'] == 'ɪ') {
      _alt(phones.last, 'n', _low);
    }
    for (var k = 1; k < phones.length - 1; k++) {
      if (['t', 'd'].contains(phones[k]['ipa']) &&
          (phones[k - 1]['nucleus'] == true ||
              ['ɹ', 'n'].contains(phones[k - 1]['ipa'])) &&
          phones[k + 1]['nucleus'] == true &&
          phones[k + 1]['_stress'] == 0) {
        _alt(phones[k], 'ɾ', _medium);
        if (phones[k]['ipa'] == 't') _alt(phones[k], 'd', _medium);
      }
    }
    for (final phone in phones) {
      phone.remove('_stress');
    }
    return syllables;
  }

  void _alt(Map<String, dynamic> phone, String ipa, double prior) {
    if (phone['ipa'] == ipa) return;
    final alternatives = phone['alts'] as List;
    final i = alternatives.indexWhere((p) => p[0] == ipa);
    if (i < 0) {
      alternatives.add([ipa, prior]);
    } else if ((alternatives[i][1] as num) < prior) {
      alternatives[i] = [ipa, prior];
    }
  }

  void _connected(List<Map<String, dynamic>> words) {
    List<Map<String, dynamic>> phones(Map w) => [
      for (final syllable in w['syllables'] as List)
        ...(syllable['phones'] as List).cast<Map<String, dynamic>>(),
    ];
    for (var i = 0; i < words.length; i++) {
      final current = phones(words[i]);
      final next = i + 1 < words.length ? phones(words[i + 1]) : null;
      if (current.isEmpty) continue;
      final last = current.last;
      final beforeVowel = next != null && next.first['nucleus'] == true;
      final beforeConsonant = next != null && next.first['nucleus'] != true;
      if (['t', 'd'].contains(last['ipa']) &&
          current.length > 1 &&
          beforeVowel &&
          (current[current.length - 2]['nucleus'] == true ||
              ['ɹ', 'n'].contains(current[current.length - 2]['ipa']))) {
        _alt(last, 'ɾ', _medium);
        if (last['ipa'] == 't') _alt(last, 'd', _medium);
      }
      if (['t', 'd'].contains(last['ipa']) &&
          current.length > 1 &&
          current[current.length - 2]['nucleus'] != true &&
          current[current.length - 2]['ipa'] != 'ɹ') {
        _alt(last, '', beforeConsonant ? _medium : _low);
      }
      if (last['ipa'] == 't' && beforeConsonant) _alt(last, 'ʔ', _low);
      if (i > 0 &&
          _hWeak.contains(words[i]['_spelling']) &&
          current.first['ipa'] == 'h') {
        _alt(current.first, '', _common);
      }
      if (words[i]['_spelling'] == 'the' && beforeVowel) {
        _alt(last, 'i', _common);
      }
    }
  }
}
