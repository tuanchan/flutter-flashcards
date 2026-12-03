import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'edge_tts_protocol/edge_tts_utils.dart';
import 'edge_tts_protocol/license.dart';

class SpeakingTtsConfig {
  final String provider, edgeVoice, geminiModel, geminiVoice, style;
  final int rate;
  final bool prepareAudio;
  const SpeakingTtsConfig({
    this.provider = 'edge',
    this.edgeVoice = '',
    this.geminiModel = 'gemini-3.8-flash-tts',
    this.geminiVoice = 'Kore',
    this.style =
        'Clear, natural pronunciation for language learning. Speak at a moderate pace with natural pauses.',
    this.rate = 0,
    this.prepareAudio = true,
  });
  factory SpeakingTtsConfig.fromJson(Map<String, dynamic> json) =>
      SpeakingTtsConfig(
        provider: json['provider'] == 'gemini' ? 'gemini' : 'edge',
        edgeVoice: json['edgeVoice']?.toString() ?? '',
        geminiModel: json['geminiModel']?.toString() ?? 'gemini-3.8-flash-tts',
        geminiVoice: json['geminiVoice']?.toString() ?? 'Kore',
        style: json['style']?.toString() ?? const SpeakingTtsConfig().style,
        rate: (json['rate'] as num? ?? 0).toInt().clamp(-50, 50),
        prepareAudio: json['prepareAudio'] != false,
      );
  Map<String, dynamic> toJson() => {
    'provider': provider,
    'edgeVoice': edgeVoice,
    'geminiModel': geminiModel,
    'geminiVoice': geminiVoice,
    'style': style,
    'rate': rate,
    'prepareAudio': prepareAudio,
  };
}

class SpeakingTtsCancelled implements Exception {}

/// Serializes generation, deduplicates requests, and caches complete audio only.
class SpeakingTtsClient {
  static bool _licenseAdded = false;
  SpeakingTtsClient() {
    if (!_licenseAdded) {
      _licenseAdded = true;
      LicenseRegistry.addLicense(
        () => Stream<LicenseEntry>.value(
          LicenseEntryWithLineBreaks([
            'flutter_edge_tts (protocol utilities)',
          ], edgeTtsProtocolLicense),
        ),
      );
    }
  }
  static const token = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0';
  int _generation = 0;
  bool _disposed = false;
  HttpClient? _http;
  WebSocket? _socket;
  Future<void> _queue = Future.value();
  final _pending = <String, Future<File>>{};
  void _check(int generation) {
    if (_disposed || generation != _generation) throw SpeakingTtsCancelled();
  }

  void cancel() {
    _generation++;
    _pending.clear();
    _http?.close(force: true);
    _http = null;
    unawaited(_socket?.close());
    _socket = null;
  }

  void dispose() {
    _disposed = true;
    cancel();
  }

  static String normalize(String text) => text
      .replaceAll('\u00a0', ' ')
      .replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  static String defaultEdgeVoice(String language) {
    final code = language.toLowerCase().replaceAll('_', '-');
    if (code == 'en-gb') return 'en-GB-SoniaNeural';
    return const {
          'zh': 'zh-CN-XiaoxiaoNeural',
          'en': 'en-US-JennyNeural',
          'vi': 'vi-VN-HoaiMyNeural',
          'ja': 'ja-JP-NanamiNeural',
          'ko': 'ko-KR-SunHiNeural',
          'de': 'de-DE-KatjaNeural',
          'fr': 'fr-FR-DeniseNeural',
          'es': 'es-ES-ElviraNeural',
          'ru': 'ru-RU-SvetlanaNeural',
        }[code.split('-').first] ??
        'zh-CN-XiaoxiaoNeural';
  }

  Future<File> audio({
    required String text,
    required String language,
    required SpeakingTtsConfig config,
    required String apiKey,
  }) {
    text = normalize(text);
    if (text.isEmpty)
      return Future.error(const FormatException('Câu đọc đang trống.'));
    if (text.length > 20000)
      return Future.error(
        const FormatException(
          'Câu đọc quá dài. Hãy chia script thành các câu ngắn hơn.',
        ),
      );
    final voice = config.provider == 'edge'
        ? (config.edgeVoice.isEmpty ||
                  config.edgeVoice.split('-').first.toLowerCase() !=
                      language
                          .replaceAll('_', '-')
                          .split('-')
                          .first
                          .toLowerCase()
              ? defaultEdgeVoice(language)
              : config.edgeVoice)
        : config.geminiVoice;
    final id = sha256
        .convert(
          utf8.encode(
            jsonEncode([
              text,
              language,
              config.provider,
              voice,
              config.geminiModel,
              config.style,
              config.rate,
            ]),
          ),
        )
        .toString();
    final existing = _pending[id];
    if (existing != null) return existing;
    final generation = _generation;
    final completer = Completer<File>();
    final future = completer.future;
    _pending[id] = future;
    _queue = _queue.then((_) async {
      try {
        _check(generation);
        final dir = Directory(
          '${(await getTemporaryDirectory()).path}/speaking_tts',
        );
        await dir.create(recursive: true);
        _check(generation);
        final file = File(
          '${dir.path}/$id.${config.provider == 'edge' ? 'mp3' : 'wav'}',
        );
        if (await file.exists() && await file.length() > 44) {
          _check(generation);
          completer.complete(file);
          return;
        }
        final bytes = config.provider == 'edge'
            ? await _edge(text, voice, config.rate, generation)
            : await _gemini(text, language, config, apiKey, generation);
        _check(generation);
        final partial = File('${file.path}.$generation.part');
        try {
          await partial.writeAsBytes(bytes, flush: true);
          _check(generation);
          await partial.rename(file.path);
        } finally {
          if (await partial.exists()) await partial.delete();
        }
        completer.complete(file);
        // A bounded temporary cache; the OS can also reclaim it.
        unawaited(_trim(dir, file.path));
      } catch (error, stack) {
        completer.completeError(error, stack);
      } finally {
        if (identical(_pending[id], future)) _pending.remove(id);
      }
    });
    return future;
  }

  Future<void> _trim(Directory dir, String keep) async {
    try {
      final files = await dir
          .list()
          .where((f) => f is File && !f.path.endsWith('.part'))
          .cast<File>()
          .toList();
      final dated = await Future.wait(
        files.map((f) async => (f, await f.stat())),
      );
      dated.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
      var bytes = dated.fold<int>(0, (sum, entry) => sum + entry.$2.size);
      var count = dated.length;
      for (final entry in dated) {
        if (bytes <= 200 * 1024 * 1024 && count <= 300) break;
        if (entry.$1.path == keep) continue;
        await entry.$1.delete();
        bytes -= entry.$2.size;
        count--;
      }
    } catch (_) {
      /* Cache eviction must not interrupt audio playback. */
    }
  }

  static List<String> _chunks(String text) {
    final chunks = <String>[];
    var chunk = StringBuffer();
    var bytes = 0;
    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      final length = utf8.encode(EdgeTtsUtils.xmlEscape(char)).length;
      if (bytes + length > 3000) {
        final full = chunk.toString();
        final boundary = RegExp(r'[\s.!?。！？,，;；]').allMatches(full).lastOrNull;
        final split = boundary != null && boundary.end > full.length ~/ 3
            ? boundary.end
            : full.length;
        chunks.add(full.substring(0, split));
        final tail = full.substring(split);
        chunk = StringBuffer(tail);
        bytes = utf8.encode(EdgeTtsUtils.xmlEscape(tail)).length;
      }
      chunk.write(char);
      bytes += length;
    }
    if (chunk.isNotEmpty) chunks.add(chunk.toString());
    return chunks;
  }

  Future<Uint8List> _edge(
    String text,
    String voice,
    int rate,
    int generation,
  ) async {
    final all = BytesBuilder(copy: false);
    for (final chunk in _chunks(text)) {
      for (var attempt = 1; ; attempt++) {
        _check(generation);
        try {
          all.add(await _edgeOnce(chunk, voice, rate, generation));
          break;
        } on SpeakingTtsCancelled {
          rethrow;
        } catch (_) {
          _check(generation);
          if (attempt == 3)
            throw const FormatException(
              'Edge TTS chưa tạo được âm thanh sau 3 lần thử. Hãy đổi giọng hoặc thử lại sau.',
            );
          await Future<void>.delayed(Duration(milliseconds: 450 * attempt));
        }
      }
    }
    return all.takeBytes();
  }

  Future<Uint8List> _edgeOnce(
    String text,
    String voice,
    int rate,
    int generation,
  ) async {
    final uri = Uri.https(
      'speech.platform.bing.com',
      '/consumer/speech/synthesize/readaloud/edge/v1',
      {
        'TrustedClientToken': token,
        'ConnectionId': EdgeTtsUtils.generateConnectionId(),
        'Sec-MS-GEC': EdgeTtsUtils.generateSecMsGecV2(token),
        'Sec-MS-GEC-Version': '2-143.0.3650.75',
      },
    );
    final client = HttpClient()
      ..userAgent = _userAgent
      ..connectionTimeout = const Duration(seconds: 20);
    _http = client;
    WebSocket? socket;
    try {
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 20));
      _check(generation);
      request.headers.set('Connection', 'Upgrade');
      request.headers.set('Upgrade', 'websocket');
      request.headers.set(
        'Sec-WebSocket-Key',
        EdgeTtsUtils.generateWebSocketKey(),
      );
      request.headers.set('Sec-WebSocket-Version', '13');
      request.headers.set(
        'Origin',
        'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
      );
      request.headers.set('Cache-Control', 'no-cache');
      request.headers.set('Cookie', 'muid=${EdgeTtsUtils.generateMuid()};');
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      _check(generation);
      if (response.statusCode != 101)
        throw const FormatException('Edge TTS từ chối kết nối.');
      final raw = await response.detachSocket();
      if (_disposed || generation != _generation) {
        raw.destroy();
        throw SpeakingTtsCancelled();
      }
      socket = WebSocket.fromUpgradedSocket(raw, serverSide: false);
      _socket = socket;
      final timestamp = EdgeTtsUtils.formatJsTimestamp();
      socket.add(
        'X-Timestamp:$timestamp\r\nContent-Type:application/json; charset=utf-8\r\nPath:speech.config\r\n\r\n${jsonEncode({
          'context': {
            'synthesis': {
              'audio': {
                'metadataoptions': {'sentenceBoundaryEnabled': 'false', 'wordBoundaryEnabled': 'false'},
                'outputFormat': 'audio-24khz-48kbitrate-mono-mp3',
              },
            },
          },
        })}\r\n',
      );
      final escapedVoice = EdgeTtsUtils.xmlEscape(voice);
      final ssml =
          "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'><voice name='$escapedVoice'><prosody pitch='+0Hz' rate='${rate >= 0 ? '+' : ''}$rate%' volume='+0%'>${EdgeTtsUtils.xmlEscape(text)}</prosody></voice></speak>";
      socket.add(
        'X-RequestId:${EdgeTtsUtils.generateRequestId()}\r\nContent-Type:application/ssml+xml\r\nX-Timestamp:${timestamp}Z\r\nPath:ssml\r\n\r\n$ssml',
      );
      final bytes = BytesBuilder(copy: false);
      var ended = false;
      await for (final event in socket.timeout(const Duration(seconds: 40))) {
        _check(generation);
        if (event is String) {
          if (event.contains('Path:turn.end')) {
            ended = true;
            break;
          }
        } else if (event is List<int> && event.length >= 2) {
          final size = (event[0] << 8) | event[1];
          if (size + 2 > event.length)
            throw const FormatException(
              'Edge TTS trả gói âm thanh không hợp lệ.',
            );
          final header = utf8.decode(
            event.sublist(2, size + 2),
            allowMalformed: true,
          );
          if (header.contains('Path:audio')) bytes.add(event.sublist(size + 2));
        }
      }
      _check(generation);
      if (!ended || bytes.isEmpty)
        throw const FormatException('Edge TTS trả âm thanh chưa hoàn chỉnh.');
      return bytes.takeBytes();
    } finally {
      await socket?.close();
      client.close(force: true);
      if (identical(_socket, socket)) _socket = null;
      if (identical(_http, client)) _http = null;
    }
  }

  Future<List<Map<String, String>>> edgeVoices() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(
        Uri.https(
          'speech.platform.bing.com',
          '/consumer/speech/synthesize/readaloud/voices/list',
          {'trustedclienttoken': token},
        ),
      );
      request.headers.set('User-Agent', _userAgent);
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      if (response.statusCode != 200)
        throw const FormatException('Không tải được giọng Edge TTS.');
      final raw = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 20));
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map(
            (v) => <String, String>{
              'id': v['ShortName'].toString(),
              'label': '${v['FriendlyName']} · ${v['Gender']}',
              'locale': v['Locale'].toString(),
            },
          )
          .toList();
    } finally {
      client.close(force: true);
    }
  }

  Future<Uint8List> _gemini(
    String text,
    String language,
    SpeakingTtsConfig config,
    String apiKey,
    int generation,
  ) async {
    if (apiKey.trim().isEmpty)
      throw const FormatException('Hãy cấu hình API key Gemini.');
    final modern = config.geminiModel.startsWith('gemini-3.8');
    final style =
        '${config.style} Language: $language. ${config.rate == 0 ? '' : 'Speaking speed: ${100 + config.rate}% of normal.'}';
    final payload = modern
        ? <String, dynamic>{
            'model': config.geminiModel,
            'input': [
              {
                'type': 'user_input',
                'content': [
                  {
                    'type': 'text',
                    'text': text,
                    'annotations': [
                      {'type': 'speech_metadata', 'style': style},
                    ],
                  },
                ],
              },
            ],
            'response_format': {'type': 'audio'},
            'generation_config': {
              'speech_config': [
                {'voice': config.geminiVoice},
              ],
            },
          }
        : <String, dynamic>{
            'contents': [
              {
                'parts': [
                  {'text': '$style\nRead exactly this text:\n$text'},
                ],
              },
            ],
            'generationConfig': {
              'responseModalities': ['AUDIO'],
              'speechConfig': {
                'voiceConfig': {
                  'prebuiltVoiceConfig': {'voiceName': config.geminiVoice},
                },
              },
            },
          };
    final path = modern
        ? '/v1beta/interactions'
        : '/v1beta/models/${config.geminiModel}:generateContent';
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    _http = client;
    try {
      final request = await client
          .postUrl(Uri.https('generativelanguage.googleapis.com', path))
          .timeout(const Duration(seconds: 20));
      _check(generation);
      request.headers.contentType = ContentType.json;
      request.headers.set('x-goog-api-key', apiKey.trim());
      request.write(jsonEncode(payload));
      final response = await request.close().timeout(
        const Duration(seconds: 120),
      );
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 120));
      _check(generation);
      if (response.statusCode != 200) {
        throw FormatException(switch (response.statusCode) {
          429 =>
            'Gemini TTS hết quota hoặc vượt giới hạn tốc độ. Hãy chờ hoặc chuyển sang Edge TTS.',
          400 =>
            'Gemini TTS không chấp nhận model, giọng hoặc nội dung đã chọn.',
          401 || 403 =>
            'API key Gemini không hợp lệ hoặc chưa có quyền dùng model TTS.',
          404 => 'Model Gemini TTS đã chọn chưa khả dụng với API key này.',
          _ => 'Không tạo được giọng Gemini TTS (HTTP ${response.statusCode}).',
        });
      }
      final data = jsonDecode(body) as Map<String, dynamic>;
      final blobs = <Map>[];
      if (modern) {
        for (final step in data['steps'] as List? ?? []) {
          for (final item in step['content'] as List? ?? []) {
            if (item['type'] == 'audio' && item['data'] != null)
              blobs.add(item as Map);
          }
        }
      } else {
        for (final candidate in data['candidates'] as List? ?? []) {
          for (final part in candidate['content']?['parts'] as List? ?? []) {
            if (part['inlineData'] is Map) blobs.add(part['inlineData'] as Map);
          }
        }
      }
      if (blobs.isEmpty)
        throw const FormatException('Gemini TTS không trả âm thanh.');
      final blob = modern ? blobs.last : blobs.first;
      final bytes = base64Decode(blob['data'] as String);
      if (bytes.isEmpty)
        throw const FormatException('Gemini TTS trả âm thanh trống.');
      if (bytes.length >= 12 &&
          ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'RIFF')
        return bytes;
      final mime = (blob['mimeType'] ?? blob['mime_type'] ?? '').toString();
      if (mime.isNotEmpty &&
          !mime.toLowerCase().contains('l16') &&
          !mime.toLowerCase().contains('pcm')) {
        throw const FormatException(
          'Gemini TTS trả định dạng âm thanh chưa hỗ trợ.',
        );
      }
      final rate =
          int.tryParse(
            RegExp(r'rate=(\d+)').firstMatch(mime)?.group(1) ?? '',
          ) ??
          24000;
      return _wav(bytes, rate);
    } finally {
      client.close(force: true);
      if (identical(_http, client)) _http = null;
    }
  }

  static Uint8List _wav(Uint8List pcm, int rate) {
    final bytes = Uint8List(44 + pcm.length);
    final data = ByteData.view(bytes.buffer);
    bytes.setRange(0, 4, ascii.encode('RIFF'));
    data.setUint32(4, pcm.length + 36, Endian.little);
    bytes.setRange(8, 16, ascii.encode('WAVEfmt '));
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, rate, Endian.little);
    data.setUint32(28, rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    bytes.setRange(36, 40, ascii.encode('data'));
    data.setUint32(40, pcm.length, Endian.little);
    bytes.setRange(44, bytes.length, pcm);
    return bytes;
  }
}
