import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

/// 酷狗协议加解密（S1）。逐条对照 KugouMusic.NET 的 KGCrypto/KGUtils。
class KgCrypto {
  KgCrypto._();

  /// MD5 小写十六进制（对齐 ToHexStringLower）。
  static String md5Hex(String input) {
    if (input.isEmpty) return '';
    return md5.convert(utf8.encode(input)).toString().toLowerCase();
  }

  /// AES-256-CBC + PKCS7；Key=MD5(key) 的 UTF8，IV=末 16 字节；输出小写 Hex。
  static String aes256CbcHex(String key, String data) {
    final k = md5Hex(key);
    return _hex(_cbc(utf8.encode(k), utf8.encode(k.substring(k.length - 16)), utf8.encode(data)));
  }

  static String aes256CbcDecryptHex(String key, String hexData) {
    final k = md5Hex(key);
    return utf8.decode(_cbc(utf8.encode(k), utf8.encode(k.substring(k.length - 16)),
        _bytes(hexData), encrypt: false));
  }

  /// AES-128-CBC + PKCS7；Key=MD5(key)[0:16]，IV=[16:32]；输出 Base64。
  static String aes128CbcBase64(String key, String data) {
    final k = md5Hex(key);
    return base64.encode(_cbc(utf8.encode(k.substring(0, 16)), utf8.encode(k.substring(16, 32)), utf8.encode(data)));
  }

  static String aes128CbcDecryptBase64(String key, String b64) {
    final k = md5Hex(key);
    return utf8.decode(_cbc(utf8.encode(k.substring(0, 16)), utf8.encode(k.substring(16, 32)),
        base64.decode(b64), encrypt: false));
  }

  /// RSA PKCS#1 v1.5，输出小写 Hex。
  static String rsaPkcs1Hex({required BigInt n, required BigInt e, required String data}) {
    final len = (n.bitLength + 7) >> 3;
    final body = utf8.encode(data);
    final ps = List<int>.filled(len - body.length - 3, 0xff);
    return _hex(_modPow([0x00, 0x02, ...ps, 0x00, ...body], n, e, len));
  }

  /// RSA 裸填充，输出小写 Hex。
  ///
  /// 与参照实现一致：把明文放在**块首**、尾部补零到模长（不是常见的左补零），
  /// 再按无符号大端整数做 modPow。登录 pk 用错这个顺序会被服务端判参数错误。
  static String rsaRawHex({required BigInt n, required BigInt e, required String data}) {
    final len = (n.bitLength + 7) >> 3;
    final body = utf8.encode(data);
    final block = body.length >= len
        ? body.sublist(0, len)
        : [...body, ...List<int>.filled(len - body.length, 0)];
    return _hex(_modPow(block, n, e, len));
  }

  /// KRC：Base64 → 去 4 字节 → 16 字节密钥循环 XOR → zlib。
  static String krcDecode(String base64Str) {
    if (base64Str.isEmpty) return '';
    const key = [64, 71, 97, 119, 94, 50, 116, 71, 81, 54, 49, 45, 206, 210, 110, 105];
    try {
      final bytes = base64.decode(base64Str);
      if (bytes.length <= 4) return '';
      for (var i = 4; i < bytes.length; i++) {
        bytes[i] = bytes[i] ^ key[(i - 4) % key.length];
      }
      return utf8.decode(ZLibDecoder().decodeBytes(bytes.sublist(4)));
    } catch (_) {
      return '';
    }
  }


  /// 指定 key/iv 的 AES-CBC（key 为 32 字符、iv 为 16 字符的字符串），输出小写 Hex。
  static String aesCbcHexExplicit(String key, String iv, String data) =>
      _hex(_cbc(utf8.encode(key), utf8.encode(iv), utf8.encode(data)));

  static String aesCbcDecryptExplicit(String key, String iv, String hexData) =>
      utf8.decode(_cbc(utf8.encode(key), utf8.encode(iv), _bytes(hexData), encrypt: false));

  /// 随机 key 的 AES-256（登录 params 用），返回 (密文小写Hex, 明文key)。
  static (String, String) aes256CbcHexRandom(String data) {
    final key = randomKey(16);
    return (aes256CbcHex(key, data), key);
  }

  /// 歌单/云盘接口的 AES 包装：6 位随机 key，MD5 后前 16 字符作 key、
  /// 后 16 字符作 IV（与参照实现的 PlaylistAesEncrypt 一致）。
  /// 返回 (Base64 密文, 明文 key)。
  static (String, String) playlistAesEncrypt(String data) {
    final key = randomKey(6).toLowerCase();
    final (k, iv) = _playlistKeyIv(key);
    return (base64Encode(_cbc(k, iv, utf8.encode(data))), key);
  }

  /// 解密歌单/云盘接口的响应字节。
  static String playlistAesDecrypt(List<int> cipherBytes, String key) {
    final (k, iv) = _playlistKeyIv(key);
    return utf8.decode(_cbc(k, iv, cipherBytes, encrypt: false));
  }

  static (List<int>, List<int>) _playlistKeyIv(String key) {
    final md5Key = md5Hex(key);
    return (
      utf8.encode(md5Key.substring(0, 16)),
      utf8.encode(md5Key.substring(16, 32)),
    );
  }

  /// 随机小写字母数字串。
  static String randomKey(int length) {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random.secure();
    return List.generate(length, (_) => alphabet[rnd.nextInt(alphabet.length)]).join();
  }

  static List<int> _cbc(List<int> key, List<int> iv, List<int> data, {bool encrypt = true}) {
    final cipher = PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(AESEngine()))
      ..init(
          encrypt,
          PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
              ParametersWithIV<KeyParameter>(KeyParameter(Uint8List.fromList(key)),
                  Uint8List.fromList(iv)),
              null));
    return cipher.process(Uint8List.fromList(data));
  }

  static List<int> _modPow(List<int> block, BigInt n, BigInt e, int len) {
    final v = BigInt.parse('0${_hex(block)}', radix: 16).modPow(e, n);
    final hex = v.toRadixString(16).padLeft(len * 2, '0');
    return [for (var i = 0; i < len; i++) int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16)];
  }

  static String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

  static List<int> _bytes(String hex) =>
      [for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)];
}
