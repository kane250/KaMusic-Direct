import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 直连会话（S2）。字段对齐参照实现的 userid/token/t1/vip。
class KgSession {
  const KgSession({
    this.userid = '0',
    this.token = '',
    this.t1 = '',
    this.vipType = 0,
    this.vipToken = '',
    this.nickname = '',
    this.avatar = '',
    this.savedAt,
  });

  final String userid;
  final String token;
  final String t1;
  final int vipType;
  final String vipToken;
  final String nickname;
  final String avatar;
  final DateTime? savedAt;

  bool get isLoggedIn => userid != '0' && token.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'userid': userid,
        'token': token,
        't1': t1,
        'vipType': vipType,
        'vipToken': vipToken,
        'nickname': nickname,
        'avatar': avatar,
        'savedAt': (savedAt ?? DateTime.now()).millisecondsSinceEpoch,
      };

  factory KgSession.fromJson(Map<String, dynamic> json) => KgSession(
        userid: '${json['userid'] ?? '0'}',
        token: '${json['token'] ?? ''}',
        t1: '${json['t1'] ?? ''}',
        vipType: (json['vipType'] as num?)?.toInt() ?? 0,
        vipToken: '${json['vipToken'] ?? ''}',
        nickname: '${json['nickname'] ?? ''}',
        avatar: '${json['avatar'] ?? ''}',
        savedAt: json['savedAt'] is int
            ? DateTime.fromMillisecondsSinceEpoch(json['savedAt'] as int)
            : null,
      );

  KgSession copyWith({
    String? userid,
    String? token,
    String? t1,
    int? vipType,
    String? vipToken,
    String? nickname,
    String? avatar,
  }) =>
      KgSession(
        userid: userid ?? this.userid,
        token: token ?? this.token,
        t1: t1 ?? this.t1,
        vipType: vipType ?? this.vipType,
        vipToken: vipToken ?? this.vipToken,
        nickname: nickname ?? this.nickname,
        avatar: avatar ?? this.avatar,
        savedAt: DateTime.now(),
      );
}

/// 会话持久化：冷启动恢复失败一律降级为匿名，不阻断启动。
class KgSessionStore {
  KgSessionStore({SharedPreferences? prefs}) : _prefs = prefs;

  static const _keySession = 'kg.session';
  static const _keyCookies = 'kg.cookies';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _p() async => _prefs ??= await SharedPreferences.getInstance();

  Future<KgSession> load() async {
    try {
      final prefs = await _p();
      final raw = prefs.getString(_keySession);
      if (raw == null || raw.isEmpty) return const KgSession();
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return const KgSession();
      return KgSession.fromJson(json);
    } catch (_) {
      return const KgSession();
    }
  }

  Future<void> save(KgSession session) async {
    final prefs = await _p();
    await prefs.setString(_keySession, jsonEncode(session.toJson()));
  }

  Future<void> clear() async {
    final prefs = await _p();
    await prefs.remove(_keySession);
    await prefs.remove(_keyCookies);
  }

  Future<void> saveCookies(String encoded) async {
    final prefs = await _p();
    await prefs.setString(_keyCookies, encoded);
  }

  Future<String?> loadCookies() async {
    final prefs = await _p();
    return prefs.getString(_keyCookies);
  }
}
