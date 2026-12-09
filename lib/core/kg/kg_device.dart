import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'kg_crypto.dart';

/// 设备身份（S2）。对齐参照实现：mid = 十进制(MD5(guid))，uuid = MD5(dfid+mid)。
class KgDevice {
  const KgDevice({required this.mid, required this.uuid, required this.dfid, this.guid = ''});

  final String guid;
  final String mid;
  final String uuid;
  final String dfid;

  /// 未注册设备：dfid 为 "-"，uuid 仍按公式计算。
  factory KgDevice.fromGuid(String guid, {String dfid = '-'}) {
    final mid = midFromGuid(guid);
    return KgDevice(guid: guid, mid: mid, uuid: uuidFrom(dfid: dfid, mid: mid), dfid: dfid);
  }

  static String midFromGuid(String guid) {
    final hex = KgCrypto.md5Hex(guid);
    if (hex.isEmpty) return '0';
    return BigInt.parse('0$hex', radix: 16).toString();
  }

  static String uuidFrom({required String dfid, required String mid}) =>
      KgCrypto.md5Hex('$dfid$mid');

  KgDevice withDfid(String newDfid) =>
      KgDevice(guid: guid, mid: mid, uuid: uuidFrom(dfid: newDfid, mid: mid), dfid: newDfid);

  Map<String, dynamic> toJson() => {'mid': mid, 'uuid': uuid, 'dfid': dfid};

  @override
  String toString() => 'KgDevice(mid=${mid.length > 6 ? mid.substring(0, 6) : mid}…, dfid=$dfid)';
}

/// 设备身份持久化。首次生成随机 guid；dfid 保持 "-" 直到设备注册成功。
class KgDeviceStore {
  KgDeviceStore({SharedPreferences? prefs}) : _prefs = prefs;

  static const _keyGuid = 'kg.device.guid';
  static const _keyMid = 'kg.device.mid';
  static const _keyUuid = 'kg.device.uuid';
  static const _keyDfid = 'kg.device.dfid';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _p() async => _prefs ??= await SharedPreferences.getInstance();

  Future<KgDevice> load() async {
    final prefs = await _p();
    var guid = prefs.getString(_keyGuid);
    if (guid == null || guid.isEmpty) {
      guid = _newGuid();
      await prefs.setString(_keyGuid, guid);
    }
    final dfid = prefs.getString(_keyDfid) ?? '-';
    final saved = prefs.getString(_keyMid);
    final mid = (saved == null || saved.isEmpty) ? KgDevice.midFromGuid(guid) : saved;
    final uuid = KgDevice.uuidFrom(dfid: dfid, mid: mid);
    await prefs.setString(_keyMid, mid);
    await prefs.setString(_keyUuid, uuid);
    return KgDevice(guid: guid, mid: mid, uuid: uuid, dfid: dfid);
  }

  Future<void> saveDfid(String dfid) async {
    final prefs = await _p();
    await prefs.setString(_keyDfid, dfid);
    final mid = prefs.getString(_keyMid) ?? '';
    await prefs.setString(_keyUuid, KgDevice.uuidFrom(dfid: dfid, mid: mid));
  }

  static String _newGuid() {
    final rnd = Random.secure();
    return List.generate(16, (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}

/// 极简 CookieJar：按域保存，供少数认 Cookie 的老接口使用。
class KgCookieJar {
  KgCookieJar([Map<String, Map<String, String>>? initial])
      : _store = initial ?? <String, Map<String, String>>{};

  final Map<String, Map<String, String>> _store;

  void set(String domain, Map<String, String> cookies) {
    _store.putIfAbsent(domain, () => {}).addAll(cookies);
  }

  Map<String, String> forHost(String host) {
    final result = <String, String>{};
    for (final entry in _store.entries) {
      final d = entry.key;
      if (host == d || host.endsWith('.$d')) result.addAll(entry.value);
    }
    return result;
  }

  String headerFor(String host) =>
      forHost(host).entries.map((e) => '${e.key}=${e.value}').join('; ');

  void clear() => _store.clear();

  Map<String, dynamic> toJson() => _store;

  factory KgCookieJar.fromJson(Map<String, dynamic> json) {
    final store = <String, Map<String, String>>{};
    json.forEach((k, v) {
      if (v is Map) store[k] = v.map((kk, vv) => MapEntry('$kk', '$vv'));
    });
    return KgCookieJar(store);
  }

  String encode() => jsonEncode(_store);
}
