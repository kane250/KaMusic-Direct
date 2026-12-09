import 'dart:convert';

import 'package:archive/archive.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:kamusic/core/kg/kg_config.dart';
import 'package:kamusic/core/kg/kg_crypto.dart';
import 'package:kamusic/core/kg/kg_signer.dart';
import 'package:kamusic/core/kg/kg_transport.dart';

void main() {
  group('KgCrypto', () {
    test('MD5 小写标准向量', () {
      expect(KgCrypto.md5Hex('abc'), '900150983cd24fb0d6963f7d28e17f72');
    });

    test('AES-256 往返一致，密文为小写 Hex', () {
      const key = 'k3y';
      const plain = '{"a":1}';
      final cipher = KgCrypto.aes256CbcHex(key, plain);
      expect(RegExp(r'^[0-9a-f]+$').hasMatch(cipher), isTrue);
      expect(KgCrypto.aes256CbcDecryptHex(key, cipher), plain);
    });

    test('AES-128 往返一致，密文为 Base64', () {
      const key = 'abcdef';
      const plain = '{"listid":"1"}';
      final b64 = KgCrypto.aes128CbcBase64(key, plain);
      expect(KgCrypto.aes128CbcDecryptBase64(key, b64), plain);
    });

    test('RSA PKCS#1 填充结构（e=1 时为原文填充块）', () {
      final n = BigInt.parse('ff' * 128, radix: 16);
      final hex = KgCrypto.rsaPkcs1Hex(n: n, e: BigInt.one, data: 'x');
      expect(hex.length, 256);
      expect(hex.startsWith('0002'), isTrue);
      expect(hex.endsWith('78'), isTrue); // 'x' = 0x78
    });

    test('RSA 裸加密为右补零（对齐参照实现）', () {
      final n = BigInt.parse('ff' * 128, radix: 16);
      // e=1 时结果为填充块本身：明文在块首、尾部补零
      final hex = KgCrypto.rsaRawHex(n: n, e: BigInt.one, data: 'AB');
      expect(hex.length, 256);
      expect(hex.startsWith('4142'), isTrue); // 'A''B'
      expect(hex.endsWith('00'), isTrue);
    });

    test('KRC 解码：构造合法载荷可还原', () {
      // 明文 -> zlib -> 前置 4 字节 -> 16 字节密钥 XOR -> base64
      final payload = utf8.encode('[0,100]hello');
      final z = ZLibEncoder().encode(payload);
      const key = [64, 71, 97, 119, 94, 50, 116, 71, 81, 54, 49, 45, 206, 210, 110, 105];
      final bytes = <int>[0, 0, 0, 0, ...z];
      for (var i = 4; i < bytes.length; i++) {
        bytes[i] = bytes[i] ^ key[(i - 4) % key.length];
      }
      expect(KgCrypto.krcDecode(base64.encode(bytes)), '[0,100]hello');
    });

    test('歌单 AES：加密后可解密回原文', () {
      const text = '{"page":1,"pagesize":30,"getkmr":1}';
      final (cipherB64, key) = KgCrypto.playlistAesEncrypt(text);
      expect(key.length, 6);
      final plain = KgCrypto.playlistAesDecrypt(base64.decode(cipherB64), key);
      expect(plain, text);
    });
  });

  group('KgSigner', () {
    test('Default 与参数顺序无关', () {
      expect(KgSigner.signSalt('S', {'b': '2', 'a': '1'}),
          KgSigner.signSalt('S', {'a': '1', 'b': '2'}));
    });

    test('V5 为 32 位小写 Hex', () {
      final v5 = KgSigner.signV5(hash: 'H', salt: 'S', appid: 3116, mid: 'M', userid: '0');
      expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(v5), isTrue);
    });
  });

  group('KgRequestBuilder', () {
    test('注入身份参数并附带风控头与签名', () {
      final req = KgRequestBuilder.build(
        baseUrl: KgConfig.hostGateway,
        path: '/v2/search/song',
        identity: const KgIdentity(mid: 'MID', userid: '0'),
        params: {'keyword': '晴天'},
        router: 'complexsearch',
        clientTimeMs: 1700000000000,
      );
      final q = req.uri.queryParameters;
      expect(q['appid'], '3116');
      expect(q['clienttime'], '1700000000000');
      expect(q['dfid'], '-');
      expect(q['signature']!.length, 32);
      expect(req.headers['x-router'], 'complexsearch');
      expect(req.headers['kg-rf'], KgConfig.riskHeaders['kg-rf']);
      expect(req.headers['User-Agent'], KgConfig.uaLite);
    });

    test('签名覆盖（除 signature 外）全部参数', () {
      final req = KgRequestBuilder.build(
        baseUrl: KgConfig.hostGateway,
        path: '/x',
        identity: const KgIdentity(mid: 'MID'),
        params: {'keyword': 'a'},
        clientTimeMs: 1700000000000,
      );
      final q = Map<String, String>.of(req.uri.queryParameters)..remove('signature');
      expect(req.uri.queryParameters['signature'], KgSigner.signSalt(KgConfig.saltLite, q));
    });

    test('登录后带 token', () {
      final req = KgRequestBuilder.build(
        baseUrl: KgConfig.hostGateway,
        path: '/x',
        identity: const KgIdentity(token: 'T1'),
        clientTimeMs: 1,
      );
      expect(req.uri.queryParameters['token'], 'T1');
    });
  });
}
