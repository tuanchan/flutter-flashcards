import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:jose/jose.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// OAuth tokens never enter SharedPreferences, logs, prompts or app assets.
class ChatGptAuth {
  static const _privateBrowser = MethodChannel('toeic/private-auth');
  final FlutterSecureStorage storage;
  final http.Client client;
  ChatGptAuth({required this.storage, required this.client});
  static const _recordKey = 'flashcards-chatgpt-direct-account-v1';
  static const _hostKey = 'flashcards-chatgpt-direct-host-v1';
  static const _registrationKey = 'flashcards-chatgpt-direct-registration-v1';
  Map<String, dynamic>? _record;
  HttpServer? _listener;
  Completer<Map<String, String>>? _callback;
  bool _disposed = false, _signingIn = false;

  Future<void> _closePrivateBrowser() async {
    if (!Platform.isIOS) return;
    try {
      await _privateBrowser.invokeMethod<void>('close');
    } catch (_) {
      /* Always release the callback listener even if the UI closed. */
    }
  }

  String _random() => base64UrlEncode(
    List.generate(32, (_) => Random.secure().nextInt(256)),
  ).replaceAll('=', '');
  Future<Map<String, dynamic>?> saved() async {
    if (_record != null) return _record;
    final text = await storage.read(key: _recordKey);
    return _record = text == null
        ? null
        : Map<String, dynamic>.from(jsonDecode(text));
  }

  Future<Map<String, dynamic>> _json(
    Uri uri, {
    Map<String, String>? form,
  }) async {
    final response =
        await (form == null ? client.get(uri) : client.post(uri, body: form))
            .timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      String? code;
      try {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        final error = body is Map ? body['error'] : null;
        final candidate = error is Map ? error['code'] ?? error['type'] : error;
        if (candidate is String &&
            RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(candidate)) {
          code = candidate;
        }
      } catch (_) {
        /* Do not display HTML, tokens or raw server bodies. */
      }
      final phase = uri.path.contains('token')
          ? 'đổi mã đăng nhập'
          : 'xác minh phiên';
      throw FormatException(
        'OpenAI từ chối bước $phase (HTTP ${response.statusCode}${code == null ? '' : ', $code'}). Thử Đăng xuất / đổi tài khoản. Nếu vẫn lỗi, gửi mã này để kiểm tra quyền tích hợp.',
      );
    }
    return Map<String, dynamic>.from(
      jsonDecode(utf8.decode(response.bodyBytes)),
    );
  }

  Future<Map<String, dynamic>> validateIdToken(
    String token,
    String clientId, {
    String? nonce,
  }) async {
    final discovery = await _json(
      Uri.parse('https://auth.openai.com/.well-known/openid-configuration'),
    );
    final keysUri = Uri.parse(discovery['jwks_uri'] as String);
    if (keysUri.scheme != 'https' || keysUri.host != 'auth.openai.com') {
      throw const FormatException(
        'Không xác minh được nơi cấp phiên đăng nhập.',
      );
    }
    final keys = JsonWebKeyStore()
      ..addKeySet(JsonWebKeySet.fromJson(await _json(keysUri)));
    final jwt = JsonWebToken.unverified(token);
    if (!await jwt.verify(keys, allowedArguments: ['RS256'])) {
      throw const FormatException('Chữ ký phiên đăng nhập không hợp lệ.');
    }
    final claims = jwt.claims;
    if (claims.issuer.toString() != discovery['issuer'] ||
        claims.audience?.contains(clientId) != true ||
        claims.subject == null ||
        claims.expiry == null ||
        claims
            .validate(
              issuer: Uri.parse(discovery['issuer']),
              clientId: clientId,
            )
            .isNotEmpty ||
        (nonce != null && claims['nonce'] != nonce)) {
      throw const FormatException(
        'Phiên đăng nhập không khớp. Hãy đăng nhập lại.',
      );
    }
    return claims.toJson();
  }

  Future<void> _save(Map<String, dynamic> record) async {
    if (_disposed) throw const FormatException('Đã đóng đăng nhập.');
    await storage.write(key: _recordKey, value: jsonEncode(record));
    await storage.write(
      key: _registrationKey,
      value: jsonEncode({
        'clientId': record['clientId'],
        'subject': record['subject'],
        'label': record['label'],
      }),
    );
    _record = record;
  }

  Future<void> signIn() async {
    if (_signingIn) return;
    _signingIn = true;
    try {
      var host = await storage.read(key: _hostKey);
      if (host == null) {
        final bytes = List<int>.generate(
          16,
          (_) => Random.secure().nextInt(256),
        );
        bytes[6] = (bytes[6] & 15) | 64;
        bytes[8] = (bytes[8] & 63) | 128;
        final h = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
        host =
            'urn:uuid:${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
        await storage.write(key: _hostKey, value: host);
      }
      final registration = await storage.read(key: _registrationKey);
      final old =
          await saved() ??
          (registration == null
              ? null
              : Map<String, dynamic>.from(jsonDecode(registration)));
      final state = _random(), nonce = _random(), verifier = _random();
      final challenge = base64UrlEncode(
        sha256.convert(ascii.encode(verifier)).bytes,
      ).replaceAll('=', '');
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      _listener = server;
      final callback = Completer<Map<String, String>>();
      _callback = callback;
      final redirect = 'http://127.0.0.1:${server.port}/auth/callback';
      server.listen((request) async {
        request.response.headers.contentType = ContentType.html;
        request.response.headers.set('Cache-Control', 'no-store');
        final parameters = request.uri.queryParameters;
        if (request.uri.path != '/auth/callback' ||
            parameters['state'] != state) {
          request.response.statusCode = 400;
          request.response.write('Invalid callback.');
        } else {
          request.response.write(
            '<meta name="viewport" content="width=device-width"><p>Đã nhận phản hồi. Bạn có thể quay lại Flash Cards.</p>',
          );
          if (!callback.isCompleted) callback.complete(parameters);
        }
        await request.response.close();
      });
      final url = Uri.https('auth.openai.com', '/api/accounts/authorize', {
        'client_id': old?['clientId'] ?? 'dynamic_agent_client',
        if (old == null) 'agent_name_hint': 'Flash Cards',
        'ext_agent_host_id': host,
        'response_type': 'code',
        'redirect_uri': redirect,
        'scope':
            'openid profile email offline_access resource.invoke chatgpt.tokens.use.direct',
        'resource': 'https://api.openai.com/v1',
        'state': state,
        'nonce': nonce,
        'code_challenge_method': 'S256',
        'code_challenge': challenge,
      });
      if (Platform.isIOS) {
        unawaited(
          _privateBrowser
              .invokeMethod<void>('open', {'url': url.toString()})
              .catchError((Object error) {
                if (!callback.isCompleted) {
                  callback.completeError(
                    const FormatException(
                      'Đã đóng hoặc không mở được phiên đăng nhập riêng tư.',
                    ),
                  );
                }
              }),
        );
      } else {
        unawaited(
          launchUrl(url, mode: LaunchMode.externalApplication).then((opened) {
            if (!opened && !callback.isCompleted) {
              callback.completeError(
                const FormatException('Không mở được trình duyệt đăng nhập.'),
              );
            }
          }),
        );
      }
      final params = await callback.future.timeout(const Duration(minutes: 5));
      if (params['error'] != null) {
        throw const FormatException('Bạn chưa cấp quyền sử dụng gói ChatGPT.');
      }
      final clientId = params['client_id'] ?? old?['clientId'];
      if (clientId == null ||
          clientId == 'dynamic_agent_client' ||
          (old != null && clientId != old['clientId']) ||
          params['code'] == null) {
        throw const FormatException('OpenAI chưa hoàn tất đăng ký ứng dụng.');
      }
      // Preserve the issued registration even when exchanging a one-time code fails.
      await storage.write(
        key: _registrationKey,
        value: jsonEncode({...?old, 'clientId': clientId}),
      );
      final tokens = await _json(
        Uri.parse('https://auth.openai.com/api/accounts/oauth/token'),
        form: {
          'grant_type': 'authorization_code',
          'client_id': clientId,
          'code': params['code']!,
          'code_verifier': verifier,
          'redirect_uri': redirect,
          'resource': 'https://api.openai.com/v1',
        },
      );
      final claims = await validateIdToken(
        tokens['id_token'] as String,
        clientId,
        nonce: nonce,
      );
      if (old?['subject'] != null && claims['sub'] != old!['subject']) {
        throw const FormatException('Tài khoản không khớp với phiên đã lưu.');
      }
      if (!(tokens['scope'] as String? ?? '')
          .split(' ')
          .contains('chatgpt.tokens.use.direct')) {
        throw const FormatException(
          'Tài khoản chưa cấp quyền dùng gói ChatGPT trong app.',
        );
      }
      await _save({
        ...tokens,
        'clientId': clientId,
        'subject': claims['sub'],
        'label': claims['email'] ?? claims['name'] ?? 'ChatGPT',
        'expiresAt':
            DateTime.now().millisecondsSinceEpoch +
            ((tokens['expires_in'] as num?)?.toInt() ?? 3600) * 1000,
      });
    } finally {
      await _closePrivateBrowser();
      await _listener?.close(force: true);
      _listener = null;
      _callback = null;
      _signingIn = false;
    }
  }

  Future<String> accessToken() async {
    var record = await saved();
    if (record == null) {
      throw const FormatException(
        'Hãy chọn Continue with ChatGPT để đăng nhập.',
      );
    }
    if ((record['expiresAt'] as int) <
        DateTime.now().millisecondsSinceEpoch + 60000) {
      final tokens = await _json(
        Uri.parse('https://auth.openai.com/api/accounts/oauth/token'),
        form: {
          'grant_type': 'refresh_token',
          'client_id': record['clientId'],
          'refresh_token': record['refresh_token'],
          'resource': 'https://api.openai.com/v1',
        },
      );
      if (tokens['id_token'] != null) {
        final claims = await validateIdToken(
          tokens['id_token'],
          record['clientId'],
        );
        if (claims['sub'] != record['subject']) {
          throw const FormatException('Tài khoản thay đổi. Hãy đăng nhập lại.');
        }
      }
      record = {
        ...record,
        ...tokens,
        'expiresAt':
            DateTime.now().millisecondsSinceEpoch +
            ((tokens['expires_in'] as num?)?.toInt() ?? 3600) * 1000,
      };
      if (!(record['scope'] as String? ?? '')
          .split(' ')
          .contains('chatgpt.tokens.use.direct')) {
        throw const FormatException(
          'Quyền dùng gói ChatGPT đã thay đổi. Hãy đăng nhập lại.',
        );
      }
      await _save(record);
    }
    return record['access_token'] as String;
  }

  Future<void> signOut() async {
    final record = await saved();
    // A registration is bound to an account/workspace. Retain an archive for
    // recovery, but detach it when the user explicitly chooses another account.
    final registration = await storage.read(key: _registrationKey);
    if (registration != null) {
      final data = jsonDecode(registration) as Map;
      await storage.write(
        key: 'flashcards-chatgpt-registration-${data['clientId']}',
        value: registration,
      );
    }
    await storage.delete(key: _recordKey);
    await storage.delete(key: _registrationKey);
    _record = null;
    try {
      if (record != null && record['refresh_token'] != null) {
        final discovery = await _json(
          Uri.parse('https://auth.openai.com/.well-known/openid-configuration'),
        );
        final endpoint = Uri.parse(discovery['revocation_endpoint']);
        if (endpoint.scheme == 'https' && endpoint.host == 'auth.openai.com') {
          await client
              .post(
                endpoint,
                body: {
                  'token': record['refresh_token'],
                  'token_type_hint': 'refresh_token',
                  'client_id': record['clientId'],
                },
              )
              .timeout(const Duration(seconds: 12));
        }
      }
    } catch (_) {
      /* Local sign-out still works when offline. */
    }
  }

  void dispose() {
    _disposed = true;
    _record = null;
    if (_callback != null && !_callback!.isCompleted) {
      _callback!.completeError(const FormatException('Đã đóng đăng nhập.'));
    }
    _listener?.close(force: true);
    unawaited(_closePrivateBrowser());
    client.close();
  }
}
