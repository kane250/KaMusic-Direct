import 'kg_crypto.dart';

/// 酷狗请求签名（S1）。五种策略共用一个"排序拼接"内核。
class KgSigner {
  KgSigner._();

  /// Default / Register / OfficialAndroid：
  /// MD5(盐 + 按 key 升序的 k=v + body + 盐)。
  static String signSalt(String salt, Map<String, Object?> params,
      {String body = ''}) {
    final joined = _sortedPair(params);
    return KgCrypto.md5Hex('$salt$joined$body$salt');
  }

  /// V5：key = MD5(hash + 盐 + appid + mid + userid)，用于 /v5/url。
  static String signV5({
    required String hash,
    required String salt,
    required int appid,
    required String mid,
    required String userid,
  }) =>
      KgCrypto.md5Hex('$hash$salt$appid$mid$userid');

  /// Web：MD5(webSalt + 排序参数 + webSalt)，用于扫码。
  static String signWeb(String webSalt, Map<String, Object?> params) =>
      KgCrypto.md5Hex('$webSalt${_sortedPair(params)}$webSalt');

  /// 按 key 升序拼成 k=v 形式；null/空串统一按空值参与排序。
  static String _sortedPair(Map<String, Object?> params) {
    final keys = params.keys.toList()..sort();
    return keys.map((k) {
      final v = params[k];
      return '$k=${v ?? ''}';
    }).join();
  }
}
