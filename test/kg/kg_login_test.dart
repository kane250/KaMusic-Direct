import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kamusic/core/kg/kg_config.dart';
import 'package:kamusic/core/kg/kg_crypto.dart';
import 'package:kamusic/core/kg/kg_login.dart';
import 'package:kamusic/core/kg/kg_transport.dart';

void main() {
  final install = KgInstallInfo(guid: 'g' * 32, mac: 'm' * 32, dev: 'dev123');
  const identity = KgIdentity(mid: 'MID', userid: '0');

  group('登录参数', () {
    test('t1 可逆且对时间敏感', () {
      final a = KgLoginBuilder.t1(null, 1700000000000);
      expect(KgCrypto.aesCbcDecryptExplicit(
              KgLoginKeys.t1Key, KgLoginKeys.t1Iv, a),
          '|1700000000000');
      expect(KgLoginBuilder.t1(null, 1700000000001), isNot(a));
    });

    test('t1 带上一次 t1 前缀', () {
      final enc = KgLoginBuilder.t1('OLD', 123);
      expect(KgCrypto.aesCbcDecryptExplicit(
              KgLoginKeys.t1Key, KgLoginKeys.t1Iv, enc),
          'OLD|123');
    });

    test('t2 内容为 guid|hash|mac|dev|time', () {
      final enc = KgLoginBuilder.t2(install, 99);
      final raw = KgCrypto.aesCbcDecryptExplicit(
          KgLoginKeys.t2Key, KgLoginKeys.t2Iv, enc);
      expect(raw, '${'g' * 32}|${KgLoginKeys.t2FixedHash}|${'m' * 32}|dev123|99');
    });

    test('loginKey 与公式一致', () {
      expect(KgLoginBuilder.loginKey(5),
          KgCrypto.md5Hex('${KgConfig.appidLite}${KgConfig.saltLite}${KgConfig.clientverLite}5'));
    });

    test('手机号掩码', () {
      expect(KgLoginBuilder.maskMobile('13800138000'), '13*****0');
      expect(KgLoginBuilder.maskMobile('123'), '123');
    });
  });

  group('请求构造', () {
    test('发送验证码带 businessid/plat 与 login 路由', () {
      final req = KgLoginBuilder.sendCode('13800138000', identity);
      expect(req.uri.path, '/v7/send_mobile_code');
      expect(req.headers['x-router'], KgLoginKeys.loginRouter);
      final body = jsonDecode(req.body!) as Map<String, dynamic>;
      expect(body['businessid'], 5);
      expect(body['plat'], 3);
    });

    test('验证码登录体含 t1/t2/pk/params，pk 为 256 位大写 Hex', () {
      final (req, aesKey) = KgLoginBuilder.loginByCode(
        mobile: '13800138000',
        code: '1234',
        install: install,
        identity: identity,
        clientTimeMs: 1700000000000,
      );
      final body = jsonDecode(req.body!) as Map<String, dynamic>;
      expect(req.uri.path, '/v7/login_by_verifycode');
      expect(body['plat'], 1);
      expect(body['support_multi'], 1);
      expect(body['mobile'], '13*****0');
      expect(body['key'], KgLoginBuilder.loginKey(1700000000000));
      expect((body['pk'] as String).length, 256);
      expect((body['pk'] as String), body['pk'].toUpperCase());
      expect(body['gitversion'], KgLoginKeys.gitVersion);
      // params 可用返回的 key 解开
      expect(KgCrypto.aes256CbcDecryptHex(aesKey, body['params'] as String),
          jsonEncode({'mobile': '13800138000', 'code': '1234'}));
    });

    test('刷新体含固定 t3 与可解 p3', () {
      final (req, aesKey) = KgLoginBuilder.refresh(
        userid: '42',
        token: 'TK',
        install: install,
        identity: identity,
        clientTimeMs: 1700000000000,
      );
      final body = jsonDecode(req.body!) as Map<String, dynamic>;
      expect(req.uri.path, '/v5/login_by_token');
      expect(body['t3'], KgLoginKeys.t3Fixed);
      expect(body['userid'], '42');
      final p3 = KgCrypto.aesCbcDecryptExplicit(
          KgLoginKeys.appKey, KgLoginKeys.appIv, body['p3'] as String);
      expect(p3, contains('"token":"TK"'));
      expect(KgCrypto.aes256CbcDecryptHex(aesKey, body['params'] as String), '{}');
    });

    test('扫码两接口均走 Web 盐且参数齐全', () {
      final keyReq = KgLoginBuilder.qrKey(identity: identity);
      expect(keyReq.uri.path, '/v2/qrcode');
      expect(keyReq.uri.queryParameters['srcappid'], '2919');
      expect(keyReq.uri.queryParameters['signature']!.length, 32);

      final checkReq = KgLoginBuilder.qrCheck('K1', identity: identity);
      expect(checkReq.uri.path, '/v2/get_userinfo_qrcode');
      expect(checkReq.uri.queryParameters['qrcode'], 'K1');
    });
  });
}
