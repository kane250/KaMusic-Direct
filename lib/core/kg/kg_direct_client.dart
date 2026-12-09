import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/music_models.dart';
import 'kg_crypto.dart';
import 'kg_device.dart';
import 'kg_login.dart';
import 'kg_read_api.dart';
import 'kg_session.dart';
import 'kg_transport.dart';

/// 直连通道门面：把已验证的直连能力翻译成现有模型。
class KgDirectClient {
  KgDirectClient._();

  static final KgDirectClient instance = KgDirectClient._();

  static const _enabledKey = 'settings.kg_direct_enabled';

  final KgDeviceStore _deviceStore = KgDeviceStore();
  final KgSessionStore _sessionStore = KgSessionStore();
  final http.Client _http = http.Client();

  KgDevice? _device;
  KgSession _session = const KgSession();

  Future<bool> isEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_enabledKey) ?? false;
    } catch (_) {
      // 测试环境或插件不可用时按关闭处理，避免影响主链路。
      return false;
    }
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
  }

  Future<void> _warmUp() async {
    _device ??= await _deviceStore.load();
    _session = await _sessionStore.load();
  }

  bool get isLoggedIn => _session.isLoggedIn;

  Future<KgReadApi> _api() async {
    await _warmUp();
    final d = _device!;
    return KgReadApi(
      identity: KgIdentity(
        dfid: d.dfid,
        mid: d.mid,
        uuid: d.uuid,
        userid: _session.userid,
        token: _session.token,
      ),
    );
  }

  Future<KgSession> loginByCode(String mobile, String code) async {
    await _warmUp();
    final d = _device!;
    final install = KgInstallInfo(guid: d.guid, mac: _hex(32), dev: _dev());
    final (req, aesKey) = KgLoginBuilder.loginByCode(
      mobile: mobile,
      code: code,
      install: install,
      identity: KgIdentity(dfid: d.dfid, mid: d.mid, uuid: d.uuid),
    );
    final res = await _http.post(req.uri, headers: req.headers, body: req.body);
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) throw StateError('登录响应异常');
    var data = (json['data'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    if (json['status'] == 1 && data['secu_params'] is String) {
      final plain = KgCrypto.aes256CbcDecryptHex(aesKey, data['secu_params'] as String);
      final dec = jsonDecode(plain);
      if (dec is Map) data = {...data, ...dec.cast<String, dynamic>()};
    }
    if (json['status'] != 1) {
      throw StateError('${json['error'] ?? json['errmsg'] ?? '登录失败(${json['error_code']})'}');
    }
    final session = KgSession(
      userid: '${data['userid'] ?? '0'}',
      token: '${data['token'] ?? ''}',
      t1: '${data['t1'] ?? ''}',
      vipType: (data['vip_type'] as num?)?.toInt() ?? 0,
      vipToken: '${data['vip_token'] ?? ''}',
      nickname: '${data['nickname'] ?? ''}',
    );
    await _sessionStore.save(session);
    _session = session;
    return session;
  }

  Future<List<Song>> searchSongs(String keyword, {int page = 1, int pageSize = 30}) async {
    final api = await _api();
    return api.searchSongs(keyword, page: page, pageSize: pageSize);
  }

  Future<PlayUrl> songUrl(Song song, {AudioQuality quality = AudioQuality.standard}) async {
    final api = await _api();
    final hash = await _audioHash(api, song);
    final result = await api.streamUrl(
      hash,
      albumAudioId: song.hasNumericAlbumAudioId ? song.albumAudioId! : '',
      token: _session.token,
      vipToken: _session.vipToken,
      vipType: _session.vipType,
      userId: _session.userid,
    );
    if (result == null || result.url.isEmpty) {
      throw StateError('直连未返回播放地址');
    }
    return PlayUrl(
      url: result.url,
      hash: hash,
      actualBr: result.bitrate > 0 ? result.bitrate : null,
      actualFormat: result.url.contains('.flac')
          ? 'flac'
          : (result.url.contains('.mp3') ? 'mp3' : null),
    );
  }

  /// 搜索给的是混音 hash；取流必须用专辑里的音频 hash，按 albumAudioId 对齐。
  Future<String> _audioHash(KgReadApi api, Song song) async {
    final albumId = song.albumId;
    final audioId = song.albumAudioId;
    if (albumId == null || albumId.isEmpty || audioId == null || audioId.isEmpty) {
      return song.hash;
    }
    try {
      final tracks = await api.albumSongs(albumId, pageSize: 200);
      for (final t in tracks) {
        if (t.albumAudioId == audioId) return t.hash;
      }
    } catch (error) {
      debugPrint('[KaMusic][kg] album lookup failed: $error');
    }
    return song.hash;
  }

  static final _rand = Random.secure();

  static String _hex(int length) {
    const chars = '0123456789abcdef';
    return List.generate(length, (_) => chars[_rand.nextInt(16)]).join();
  }

  static String _dev() {
    const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    return List.generate(16, (_) => chars[_rand.nextInt(chars.length)]).join();
  }
}
