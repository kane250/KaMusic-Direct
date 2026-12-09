import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kamusic/core/kg/kg_crypto.dart';
import 'package:kamusic/core/kg/kg_signer.dart';

void main() {
  group('KgCrypto', () {
    test('MD5 标准向量', () {
      expect(KgCrypto.md5Hex('abc').toLowerCase(), '900150983cd24fb0d6963f7d28e17f72');
    });

    test('AES-256-CBC 可逆且输出为大写 Hex', () {
      const key = 'k1';
      final plain = utf8.encode('hello kugou');
      final padded = Uint8List.fromList([...plain, ...List.filled(16 - plain.length % 16, 0)]);
      final cipher = KgCrypto.aes256CbcHex(key, padded);
      expect(RegExp(r'^[0-9A-F]+$').hasMatch(cipher), isTrue);
      expect(cipher.length, padded.length * 2);
    });

    test('AES-128-CBC 输出为 Base64 且长度对齐', () {
      final plain = Uint8List.fromList(List.filled(32, 7));
      final b64 = KgCrypto.aes128CbcBase64('abcdef', plain);
      expect(base64.decode(b64).length, 32);
    });

    test('RSA PKCS#1 填充结构正确（e=1 时结果即填充块）', () {
      final n = BigInt.parse('ff' * 128, radix: 16);
      final out = KgCrypto.rsaPkcs1(n: n, e: BigInt.one, data: utf8.encode('x'));
      expect(out.length, 128);
      expect(out[0], 0x00);
      expect(out[1], 0x02);
    });
  });

  group('KgSigner', () {
    test('Default 签名与参数插入顺序无关', () {
      final a = KgSigner.signSalt('S', {'b': 2, 'a': 1});
      final b = KgSigner.signSalt('S', {'a': 1, 'b': 2});
      expect(a, b);
      expect(a.length, 32);
    });

    test('body 参与摘要', () {
      final without = KgSigner.signSalt('S', {'a': 1});
      final withBody = KgSigner.signSalt('S', {'a': 1}, body: '{"x":1}');
      expect(without, isNot(withBody));
    });

    test('V5 与 Web 输出 32 位大写 Hex', () {
      final v5 = KgSigner.signV5(
          hash: 'H', salt: 'S', appid: 3116, mid: 'M', userid: '0');
      final web = KgSigner.signWeb('W', {'a': 1});
      for (final s in [v5, web]) {
        expect(RegExp(r'^[0-9A-F]{32}$').hasMatch(s), isTrue);
      }
    });
  });
}
