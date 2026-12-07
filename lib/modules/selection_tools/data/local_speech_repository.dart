import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../domain/speech_practice.dart';
import 'english_pronunciation_targets.dart';

class LocalSpeechRepository implements SpeechPracticeRepository {
  final FlutterSecureStorage storage;
  final AudioRecorder recorder;
  final String language;
  LocalSpeechRepository({
    required this.storage,
    required this.recorder,
    String languageCode = 'en',
  }) : language = normalizeLanguage(languageCode);
  static String normalizeLanguage(String code) {
    final language = code.toLowerCase().replaceAll('_', '-').split('-').first;
    if (!const ['en', 'de', 'ja', 'zh', 'ko'].contains(language)) {
      throw ArgumentError.value(code, 'languageCode');
    }
    return language;
  }

  static bool supports(String code) => const [
    'en',
    'de',
    'ja',
    'zh',
    'ko',
  ].contains(code.toLowerCase().replaceAll('_', '-').split('-').first);
  static File _python() {
    final base = Platform.environment['LOCALAPPDATA'];
    final own = File('$base/FlashCardsSpeech/venv/Scripts/python.exe');
    return own.existsSync()
        ? own
        : File('$base/ToeicSpeech/venv/Scripts/python.exe');
  }

  static const _native = MethodChannel('toeic/pronunciada');
  File? _audio;
  bool _disposed = false;
  Process? _process;
  Future<void>? _starting;

  @override
  Future<SpeechSettings> settings() async {
    if (Platform.isIOS || Platform.isAndroid) {
      try {
        final status = await _native.invokeMapMethod<String, dynamic>(
          'status',
          {'language': language},
        );
        if (status?['available'] != true) {
          throw const FormatException(
            'Bản app thiếu gói ngôn ngữ Pronunciada. Hãy cài bản app đa ngôn ngữ đầy đủ.',
          );
        }
        return SpeechSettings(
          'Pronunciada · $language · offline trên điện thoại',
          true,
        );
      } on PlatformException {
        throw const FormatException(
          'Chưa mở được bộ chấm Pronunciada trên điện thoại.',
        );
      } on MissingPluginException {
        throw const FormatException(
          'Bản app chưa có bộ chấm Pronunciada C++. Hãy cập nhật app.',
        );
      }
    }
    if (Platform.isWindows) {
      final python = _python();
      final ownReady = File(
        '${Platform.environment['LOCALAPPDATA']}/FlashCardsSpeech/ready',
      );
      return SpeechSettings(
        'Pronunciada · $language · offline trên máy',
        await python.exists() && (language == 'en' || await ownReady.exists()),
      );
    }
    throw const FormatException(
      'Bộ chấm cục bộ hiện hỗ trợ iPhone, Android và Windows.',
    );
  }

  @override
  Future<SpeechSettings> configure(String region, String key) async {
    // Compatibility with the old repository contract; no service keys needed.
    return settings();
  }

  @override
  Future<String> selectedInput() async =>
      await storage.read(key: 'toeic.speech.microphone') ?? '';
  @override
  Future<void> saveInput(String id) =>
      storage.write(key: 'toeic.speech.microphone', value: id);

  @override
  Future<List<SpeechInput>> inputs() async {
    if (!await recorder.hasPermission()) {
      throw const FormatException('Chưa được cấp quyền microphone.');
    }
    if (_disposed) return [];
    return [
      for (final input in await recorder.listInputDevices())
        SpeechInput(input.id, input.label),
    ];
  }

  @override
  Future<void> start(String deviceId) => _starting = _start(deviceId);

  Future<void> _start(String deviceId) async {
    if (_disposed) return;
    final available = await settings();
    if (!available.configured) {
      throw const FormatException(
        'Chạy setup_speech.bat của Studiphe để cài bộ chấm Pronunciada.',
      );
    }
    if ((Platform.isIOS || Platform.isAndroid) && language == 'en') {
      await EnglishPronunciationTargets.load();
    }
    if (!await recorder.hasPermission()) {
      throw const FormatException(
        'Chưa được cấp quyền microphone. Kiểm tra quyền trong cài đặt thiết bị.',
      );
    }
    if (_disposed) return;
    final directory = await getTemporaryDirectory();
    if (_disposed) return;
    _audio = File(
      '${directory.path}/toeic-speaking-${DateTime.now().microsecondsSinceEpoch}.wav',
    );
    await recorder.start(
      RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
        device: deviceId.isEmpty
            ? null
            : InputDevice(id: deviceId, label: deviceId),
      ),
      path: _audio!.path,
    );
    if (_disposed) await cancel();
  }

  @override
  Future<SpeechScore> assess(String reference) async {
    try {
      final path = await recorder.stop();
      if (_disposed || path == null) {
        throw const FormatException('Chưa có bản ghi.');
      }
      final bytes = _normalizedWav(await File(path).readAsBytes());
      if (bytes.length < 3244 || bytes.length > 960044) {
        throw const FormatException(
          'Bản ghi cần dài hơn 0,1 giây và không quá 30 giây.',
        );
      }
      if (Platform.isIOS || Platform.isAndroid) {
        final target = language == 'en'
            ? (await EnglishPronunciationTargets.load()).build(reference)
            : '';
        if (_disposed) throw const FormatException('Đã đóng luyện nói.');
        try {
          final raw = await _native.invokeMethod<String>('assess', {
            'wav': bytes,
            'target': target,
            'text': reference,
            'language': language,
          });
          if (_disposed) throw const FormatException('Đã đóng luyện nói.');
          if (raw == null) {
            throw const FormatException('Bộ chấm chưa trả kết quả.');
          }
          return _nativeScore(jsonDecode(raw) as Map);
        } on PlatformException catch (error) {
          throw FormatException(
            error.code == 'speech_cancelled'
                ? 'Đã dừng luyện nói.'
                : error.code == 'speech_text_frontend'
                ? 'Chưa chuyển được văn bản thành âm đọc. Hãy kiểm tra ngôn ngữ và cài bản app đa ngôn ngữ mới nhất.'
                : error.code == 'speech_assets'
                ? 'Bản app thiếu dữ liệu phát âm. Hãy cài lại bản app đầy đủ.'
                : 'Bộ chấm trên điện thoại chưa hoàn tất. Thử đoạn ngắn hơn hoặc mở lại popup.',
          );
        }
      }
      final python = _python();
      if (!await python.exists()) {
        throw const FormatException(
          'Chạy setup_speech.bat của Studiphe để cài bộ chấm miễn phí.',
        );
      }
      final directory = await getTemporaryDirectory();
      final script = File('${directory.path}/flashcards-speech-score-v2.py');
      await script.writeAsString(
        await rootBundle.loadString('assets/web/speech-score.py'),
      );
      if (_disposed) throw const FormatException('Đã đóng luyện nói.');
      final process = await Process.start(python.path, [
        '-X',
        'utf8',
        script.path,
      ]);
      _process = process;
      if (_disposed) {
        process.kill();
        throw const FormatException('Đã dừng.');
      }
      final output = process.stdout.transform(utf8.decoder).join();
      final errors = process.stderr.drain<void>();
      process.stdin.write(
        jsonEncode({
          'text': reference,
          'audio': base64Encode(bytes),
          'language': language,
        }),
      );
      await process.stdin.close();
      final code = await process.exitCode.timeout(
        const Duration(minutes: 5),
        onTimeout: () {
          process.kill();
          return -1;
        },
      );
      await errors;
      if (code != 0) {
        throw const FormatException(
          'Bộ chấm cục bộ chưa hoàn tất. Kiểm tra cài đặt và mạng tải model lần đầu.',
        );
      }
      final data = jsonDecode(await output) as Map;
      final best = (data['NBest'] as List? ?? []).firstOrNull as Map?;
      final scores = best?['PronunciationAssessment'] as Map?;
      if (data['RecognitionStatus'] != 'Success' ||
          scores?['PronScore'] is! num) {
        throw const FormatException(
          'Không nhận diện được giọng nói rõ ràng. Hãy ghi lại gần mic hơn.',
        );
      }
      double score(Map value, String key) =>
          (value[key] as num? ?? 0).toDouble().clamp(0, 100);
      return SpeechScore(
        details: [
          if (scores?['ProsodyScore'] is num)
            'Ngữ điệu: ${(scores!['ProsodyScore'] as num).round()}/100',
          for (final tip in data['Details']?['tips'] as List? ?? [])
            tip.toString(),
          for (final word in data['Details']?['words'] as List? ?? [])
            '${word['word']}${word['stress'] is num ? ' | Trọng âm ${((word['stress'] as num) * 100).round()}%' : ''}: ${[for (final phone in word['phones'] as List? ?? []) '/${phone['ipa']}/ ${((phone['prob'] as num) * 100).round()}%${phone['heard'] == null ? '' : ' → /${phone['heard']}/'}'].join(' · ')}',
          for (final warning in data['Details']?['warnings'] as List? ?? [])
            warning.toString(),
          for (final word in data['Details']?['words'] as List? ?? [])
            ..._languageDetails(word as Map),
        ],
        overall: score(scores!, 'PronScore'),
        accuracy: score(scores, 'AccuracyScore'),
        fluency: score(scores, 'FluencyScore'),
        completeness: score(scores, 'CompletenessScore'),
        words: List.unmodifiable([
          for (final word in best?['Words'] as List? ?? [])
            SpeechWordScore(
              word['Word'] as String? ?? '',
              score(
                word['PronunciationAssessment'] as Map? ?? {},
                'AccuracyScore',
              ),
              word['PronunciationAssessment']?['ErrorType'] as String? ??
                  'None',
            ),
        ]),
      );
    } finally {
      final file = _audio;
      _audio = null;
      if (file != null && await file.exists()) await file.delete();
    }
  }

  SpeechScore _nativeScore(Map data) {
    if (data['error'] != null ||
        data['words'] is! List ||
        (data['words'] as List).isEmpty) {
      throw const FormatException(
        'Chưa chấm được đoạn này. Hãy ghi lại gần mic hơn.',
      );
    }
    final scores = data['scores'] as Map? ?? {};
    final words = data['words'] as List;
    final suggestions = <String>[];
    for (final word in words) {
      if (word['omitted'] == true) {
        suggestions.add(
          'Đọc lại từ “${word['text']}”; bản ghi chưa có từ này rõ ràng.',
        );
      } else {
        if (word['stress_prob'] is num && (word['stress_prob'] as num) < .5) {
          suggestions.add('Chú ý trọng âm của từ “${word['text']}”.');
        }
        for (final phone in word['phones'] as List? ?? []) {
          if ((phone['prob'] as num? ?? 1) < .5) {
            suggestions.add(
              'Luyện âm /${phone['ipa']}/ trong “${word['text']}”${phone['heard'] is String && (phone['heard'] as String).isNotEmpty ? '; bộ chấm nghe thành /${phone['heard']}/' : ''}.',
            );
          }
        }
      }
    }
    double scaled(dynamic value) =>
        ((value as num? ?? 0).toDouble() * 100).clamp(0, 100);
    return SpeechScore(
      overall: scaled(scores['total'] ?? data['prob']),
      accuracy: scaled(
        scores['accuracy'] ??
            words
                    .map((w) => (w['prob'] as num).toDouble())
                    .reduce((a, b) => a + b) /
                words.length,
      ),
      fluency: scaled(scores['fluency']),
      fluencyAvailable:
          scores['fluency'] is num && (scores['fluency'] as num) >= 0,
      completeness: scaled(data['completeness']),
      words: [
        for (final word in words)
          SpeechWordScore(
            word['text'] as String? ?? '',
            scaled(word['prob']),
            word['omitted'] == true
                ? 'Omission'
                : (word['prob'] as num? ?? 0) < .5
                ? 'Mispronunciation'
                : 'None',
          ),
      ],
      details: [
        if (scores['prosodic'] is num)
          'Ngữ điệu: ${scaled(scores['prosodic']).round()}/100',
        ...suggestions.take(4),
        for (final word in words)
          '${word['text']}${word['stress_prob'] is num ? ' | Trọng âm ${scaled(word['stress_prob']).round()}%' : ''}: ${[for (final phone in word['phones'] as List? ?? []) '/${phone['ipa']}/ ${scaled(phone['prob']).round()}%${phone['heard'] == null ? '' : ' → /${phone['heard']}/'}'].join(' · ')}',
        for (final warning in data['warnings'] as List? ?? [])
          warning.toString(),
        for (final word in words) ..._languageDetails(word as Map),
      ],
    );
  }

  List<String> _languageDetails(Map word) {
    final text = word['text'] ?? word['word'] ?? '';
    String percent(num value) => '${(value * 100).round()}%';
    return [
      if (word['tone_prob'] is num)
        '$text · Thanh điệu: ${percent(word['tone_prob'] as num)}',
      if (word['length_prob'] is num)
        '$text · Độ dài âm: ${percent(word['length_prob'] as num)}',
      for (final syllable in word['syllables'] as List? ?? [])
        if (syllable['tone_prob'] is num)
          '${syllable['text'] ?? text}: thanh cần đọc ${syllable['tone_expected'] ?? "?"}, '
              'nghe được ${syllable['tone_heard'] ?? "?"} · ${percent(syllable['tone_prob'] as num)}',
    ];
  }

  Uint8List _normalizedWav(Uint8List input) {
    if (input.length < 44 ||
        ascii.decode(input.sublist(0, 4), allowInvalid: true) != 'RIFF' ||
        ascii.decode(input.sublist(8, 12), allowInvalid: true) != 'WAVE') {
      throw const FormatException('Bản ghi không đúng WAV PCM.');
    }
    final view = ByteData.sublistView(input);
    int? dataOffset, dataSize;
    var formatValid = false;
    for (var offset = 12; offset + 8 <= input.length;) {
      final name = ascii.decode(
        input.sublist(offset, offset + 4),
        allowInvalid: true,
      );
      final size = view.getUint32(offset + 4, Endian.little);
      final start = offset + 8;
      if (start + size > input.length) break;
      if (name == 'fmt ' && size >= 16) {
        formatValid =
            view.getUint16(start, Endian.little) == 1 &&
            view.getUint16(start + 2, Endian.little) == 1 &&
            view.getUint32(start + 4, Endian.little) == 16000 &&
            view.getUint16(start + 14, Endian.little) == 16;
      }
      if (name == 'data') {
        dataOffset = start;
        dataSize = size;
        break;
      }
      offset = start + size + size % 2;
    }
    if (!formatValid || dataOffset == null || dataSize == null) {
      throw const FormatException('Thiết bị chưa tạo được WAV mono 16 kHz.');
    }
    final count = (dataSize.clamp(0, 960000) ~/ 2) * 2;
    final output = Uint8List(44 + count), header = ByteData(44);
    output.setRange(0, 4, ascii.encode('RIFF'));
    header.setUint32(4, 36 + count, Endian.little);
    output.setRange(8, 16, ascii.encode('WAVEfmt '));
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, 16000, Endian.little);
    header.setUint32(28, 32000, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    header.setUint32(40, count, Endian.little);
    for (final range in [
      [4, 8],
      [16, 36],
      [40, 44],
    ]) {
      output.setRange(
        range[0],
        range[1],
        header.buffer.asUint8List(),
        range[0],
      );
    }
    output.setRange(36, 40, ascii.encode('data'));
    output.setRange(44, output.length, input, dataOffset);
    return output;
  }

  @override
  Future<void> cancel() async {
    _process?.kill();
    _process = null;
    if (Platform.isIOS || Platform.isAndroid) {
      try {
        await _native.invokeMethod<void>('cancel');
      } on PlatformException {
        /* The recording is still released below. */
      } on MissingPluginException {
        /* Older app builds have no native engine. */
      }
    }
    await recorder.cancel();
    final file = _audio;
    _audio = null;
    if (file != null && await file.exists()) await file.delete();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    try {
      await _starting;
    } catch (_) {
      /* Closing a pending permission/start request. */
    }
    await cancel();
    await recorder.dispose();
  }
}
