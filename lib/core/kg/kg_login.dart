import 'dart:convert';

import 'kg_config.dart';
import 'kg_crypto.dart';
import 'kg_transport.dart';

/// 登录态加解密常量（对齐 KugouMusic.NET 的 RawLoginApi）。
class KgLoginKeys {
  KgLoginKeys._();
  static const t1Key = '5e4ef500e9597fe004bd09a46d8add98';
  static const t1Iv = '04bd09a46d8add98';
  static const t2Key = 'fd14b35e3f81af3817a20ae7adae7020';
  static const t2Iv = '17a20ae7adae7020';
  static const appKey = 'c24f74ca2820225badc01946dba4fdf7';
  static const appIv = 'adc01946dba4fdf7';
  static const t2FixedHash = '0f607264fc6318a92b9e13c65db7cd3c';
  static const t3Fixed = 'MCwwLDAsMCwwLDAsMCwwLDA=';
  static const loginRouter = 'login.user.kugou.com';
  static const gitVersion = '5f0b7c4';
  static const apiHost = 'http://login.user.kugou.com';
  static const loginHost = 'https://loginserviceretry.kugou.com';

  /// 概念版 RSA 公钥（1024 位）。
  static const rsaN = 'c40a2d0da76511f3bb1cc2bbd3afbd8bea83b4d6b05b6c13eb8920c53f1af767'
      '9b32ba0d0edb843240ef1b836efed3ee240734c14c1399fd6594d16af22f5252'
      '5d14d72e0155c6dcc8638d4f7bb94f3a0b1f4c29f991972f2a160a25eb0a9e72'
      '4336be7f69bbd319ffab1c6dd8470b021dc434f3faba89f4a2a01b33bdbdd08b';
  static final rsaE = BigInt.from(65537);
}

/// 本机安装标识（登录 t2 需要）。
class KgInstallInfo {
  const KgInstallInfo({required this.guid, required this.mac, required this.dev});
  final String guid;
  final String mac;
  final String dev;
}

/// 登录相关请求构造（S3）。
class KgLoginBuilder {
  KgLoginBuilder._();

  /// t1 = AES("|clienttimeMs") 或 AES("<上次t1>|clienttimeMs")。
  static String t1(String? lastT1, int clientTimeMs) =>
      KgCrypto.aesCbcHexExplicit(KgLoginKeys.t1Key, KgLoginKeys.t1Iv,
          '${lastT1 ?? ''}|$clientTimeMs');

  /// t2 = AES("guid|固定hash|mac|dev|clienttimeMs")。
  static String t2(KgInstallInfo install, int clientTimeMs) =>
      KgCrypto.aesCbcHexExplicit(KgLoginKeys.t2Key, KgLoginKeys.t2Iv,
          '${install.guid}|${KgLoginKeys.t2FixedHash}|${install.mac}|${install.dev}|$clientTimeMs');

  /// key = MD5(appid + salt + clientver + clienttimeMs)。
  static String loginKey(int clientTimeMs) => KgCrypto.md5Hex(
      '${KgConfig.appidLite}${KgConfig.saltLite}${KgConfig.clientverLite}$clientTimeMs');

  static String maskMobile(String mobile) => mobile.length > 10
      ? '${mobile.substring(0, 2)}*****${mobile.substring(10, 11)}'
      : mobile;

  /// 发送验证码。
  static KgRequest sendCode(String mobile, KgIdentity identity) =>
      KgRequestBuilder.build(
        baseUrl: KgLoginKeys.apiHost,
        path: '/v7/send_mobile_code',
        identity: identity,
        router: KgLoginKeys.loginRouter,
        body: jsonEncode({'businessid': 5, 'mobile': mobile, 'plat': 3}),
        salt: KgConfig.saltLite,
      );

  /// 验证码登录；返回请求与用于解密响应的随机 key。
  static (KgRequest, String) loginByCode({
    required String mobile,
    required String code,
    required KgInstallInfo install,
    required KgIdentity identity,
    String? lastT1,
    String? userid,
    int? clientTimeMs,
  }) {
    final now = clientTimeMs ?? DateTime.now().millisecondsSinceEpoch;
    final (params, aesKey) = KgCrypto.aes256CbcHexRandom(jsonEncode({'mobile': mobile, 'code': code}));
    final pkJson = jsonEncode({'clienttime_ms': now, 'key': aesKey});
    final pkHex = KgCrypto.rsaRawHex(
      n: BigInt.parse(KgLoginKeys.rsaN, radix: 16),
      e: KgLoginKeys.rsaE,
      data: pkJson,
    ).toUpperCase();
    final body = <String, Object?>{
      'plat': 1,
      'support_multi': 1,
      't1': t1(lastT1, now),
      't2': t2(install, now),
      'clienttime_ms': now,
      'mobile': maskMobile(mobile),
      'key': loginKey(now),
      'pk': pkHex,
      'params': params,
      'dfid': identity.dfid,
      'dev': install.dev,
      'gitversion': KgLoginKeys.gitVersion,
      if (userid != null && userid.isNotEmpty && userid != '0') 'userid': userid,
    };
    final req = KgRequestBuilder.build(
      baseUrl: KgLoginKeys.loginHost,
      path: '/v7/login_by_verifycode',
      extraHeaders: const {'support-calm': '1'},
      identity: identity,
      router: KgLoginKeys.loginRouter,
      body: jsonEncode(body),
      salt: KgConfig.saltLite,
    );
    return (req, aesKey);
  }

  /// 扫码：取二维码 key（Web 签名）。[identity] 必须带非空 mid，否则服务端报 20006。
  static KgRequest qrKey({KgIdentity identity = const KgIdentity(appid: KgConfig.appidWeb, clientver: KgConfig.clientverWeb)}) =>
      KgRequestBuilder.build(
        baseUrl: KgConfig.hostLoginWeb,
        path: '/v2/qrcode',
        identity: identity,
        params: {
          'appid': '${KgConfig.appidWeb}',
          'clientver': '${KgConfig.clientverWeb}',
          'type': '1',
          'plat': '4',
          'srcappid': '${KgConfig.srcappidWeb}',
          'qrcode_txt': 'https://h5.kugou.com/apps/loginQRCode/html/index.html?appid=3116&',
        },
        salt: KgConfig.saltWeb,
      );

  /// 扫码：轮询状态。[identity] 同样需要非空 mid。
  static KgRequest qrCheck(String key, {KgIdentity identity = const KgIdentity(appid: KgConfig.appidWeb, clientver: KgConfig.clientverWeb)}) =>
      KgRequestBuilder.build(
        baseUrl: KgConfig.hostLoginWeb,
        path: '/v2/get_userinfo_qrcode',
        identity: identity,
        params: {
          'plat': '4',
          'appid': '${KgConfig.appidLite}',
          'srcappid': '${KgConfig.srcappidWeb}',
          'qrcode': key,
        },
        salt: KgConfig.saltWeb,
      );

  /// Token 刷新。
  static (KgRequest, String) refresh({
    required String userid,
    required String token,
    required KgInstallInfo install,
    required KgIdentity identity,
    String? lastT1,
    int? clientTimeMs,
  }) {
    final now = clientTimeMs ?? DateTime.now().millisecondsSinceEpoch;
    final p3 = KgCrypto.aesCbcHexExplicit(KgLoginKeys.appKey, KgLoginKeys.appIv,
        jsonEncode({'clienttime': now ~/ 1000, 'token': token}));
    final (params, aesKey) = KgCrypto.aes256CbcHexRandom('{}');
    final pkHex = KgCrypto.rsaRawHex(
      n: BigInt.parse(KgLoginKeys.rsaN, radix: 16),
      e: KgLoginKeys.rsaE,
      data: jsonEncode({'clienttime_ms': now, 'key': aesKey}),
    ).toUpperCase();
    final body = <String, Object?>{
      'dfid': identity.dfid.isEmpty ? identity.dfid : '-',
      'p3': p3,
      'plat': 1,
      't1': t1(lastT1, now),
      't2': t2(install, now),
      't3': KgLoginKeys.t3Fixed,
      'pk': pkHex,
      'params': params,
      'userid': userid,
      'clienttime_ms': now,
      'dev': install.dev,
    };
    final req = KgRequestBuilder.build(
      baseUrl: KgLoginKeys.apiHost,
      path: '/v5/login_by_token',
      identity: identity,
      router: KgLoginKeys.loginRouter,
      body: jsonEncode(body),
      salt: KgConfig.saltLite,
    );
    return (req, aesKey);
  }
}
