import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/api.dart';
import 'package:pointycastle/block/aes.dart';
import 'package:pointycastle/block/modes/cbc.dart';

/// 酷狗协议加解密（S1）。纯 Dart，无平台依赖。
class KgCrypto {
  KgCrypto._();

  /// MD5 大写十六进制。
  static String md5Hex(String input, {bool upper = true}) {
    final digest = md5.convert(utf8.encode(input)).toString();
    return upper ? digest.toUpperCase() : digest;
  }

  /// AES-256-CBC，Key = MD5(key) 的 ASCII，IV = Key[16:]；输出大写 Hex。
  static String aes256CbcHex(String key, List<int> plain) {
    final keyBytes = utf8.encode(md5.convert(utf8.encode(key)).toString());
    final iv = keyBytes.sublist(16);
    final out = _cbc(keyBytes, iv, plain, encrypt: true);
    return out.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
  }

  /// AES-128-CBC，Key = MD5(key)[0:16]，IV = MD5(key)[16:32]；输出 Base64。
  static String aes128CbcBase64(String key, List<int> plain) {
    final digest = utf8.encode(md5.convert(utf8.encode(key)).toString());
    final out = _cbc(digest.sublist(0, 16), digest.sublist(16, 32), plain,
        encrypt: true);
    return base64.encode(out);
  }

  /// AES 解密（测试与调试用）。
  static Uint8List aesCbcDecrypt(List<int> key, List<int> iv, List<int> cipher) =>
      Uint8List.fromList(_cbc(key, iv, cipher, encrypt: false));

  static List<int> _cbc(List<int> key, List<int> iv, List<int> data,
      {required bool encrypt}) {
    final engine = CBCBlockCipher(AESEngine())
      ..init(encrypt, ParametersWithIV(KeyParameter(Uint8List.fromList(key)),
          Uint8List.fromList(iv)));
    final input = Uint8List.fromList(data);
    final out = Uint8List(input.length);
    for (var off = 0; off < input.length; off += engine.blockSize) {
      engine.processBlock(input, off, out, off);
    }
    return out;
  }

  /// RSA 裸填充（零填充），data 需右对齐到模长。
  static List<int> rsaRaw({required BigInt n, required BigInt e, required List<int> data}) {
    final len = (n.bitLength + 7) >> 3;
    final block = _padLeft(data, len);
    return _toBytes(BigInt.parse(_hex(block), radix: 16).modPow(e, n), len);
  }

  /// RSA PKCS#1 v1.5 填充。
  static List<int> rsaPkcs1({required BigInt n, required BigInt e, required List<int> data}) {
    final len = (n.bitLength + 7) >> 3;
    final ps = List<int>.filled(len - data.length - 3, 0xff);
    final block = <int>[0x00, 0x02, ...ps, 0x00, ...data];
    return _toBytes(BigInt.parse(_hex(block), radix: 16).modPow(e, n), len);
  }

  static String _hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static List<int> _padLeft(List<int> data, int len) {
    if (data.length >= len) return data.sublist(data.length - len);
    return List<int>.filled(len - data.length, 0)..addAll(data);
  }

  static List<int> _toBytes(BigInt value, int len) {
    final hex = value.toRadixString(16).padLeft(len * 2, '0');
    return [
      for (var i = 0; i < len; i++) int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16)
    ];
  }
}
