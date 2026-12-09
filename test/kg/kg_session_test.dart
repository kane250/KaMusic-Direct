import 'package:flutter_test/flutter_test.dart';
import 'package:kamusic/core/kg/kg_crypto.dart';
import 'package:kamusic/core/kg/kg_device.dart';
import 'package:kamusic/core/kg/kg_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('KgDevice', () {
    test('mid = 十进制(MD5(guid))', () {
      const guid = 'abc123';
      final expected = BigInt.parse('0${KgCrypto.md5Hex(guid)}', radix: 16).toString();
      expect(KgDevice.midFromGuid(guid), expected);
    });

    test('uuid = MD5(dfid+mid)', () {
      expect(KgDevice.uuidFrom(dfid: '-', mid: '123'),
          KgCrypto.md5Hex('-123'));
    });

    test('注册 dfid 后 uuid 随之变化', () {
      final d = KgDevice.fromGuid('g');
      final after = d.withDfid('DFID001');
      expect(after.dfid, 'DFID001');
      expect(after.mid, d.mid);
      expect(after.uuid, KgCrypto.md5Hex('DFID001${d.mid}'));
    });

    test('持久化后 mid 稳定、dfid 变更可写回', () async {
      SharedPreferences.setMockInitialValues({});
      final store = KgDeviceStore();
      final first = await store.load();
      final second = await store.load();
      expect(second.mid, first.mid);
      expect(first.dfid, '-');
      await store.saveDfid('DF2');
      final third = await store.load();
      expect(third.dfid, 'DF2');
      expect(third.uuid, KgCrypto.md5Hex('DF2${first.mid}'));
    });
  });

  group('KgSession', () {
    test('未登录判定与 JSON 往返', () {
      const s = KgSession();
      expect(s.isLoggedIn, isFalse);
      final restored = KgSession.fromJson(s.toJson());
      expect(restored.isLoggedIn, isFalse);
    });

    test('登录后字段完整往返', () {
      const s = KgSession(userid: '123', token: 'T', t1: 'X', vipType: 3, nickname: 'kene');
      final r = KgSession.fromJson(s.toJson());
      expect(r.isLoggedIn, isTrue);
      expect(r.userid, '123');
      expect(r.t1, 'X');
      expect(r.vipType, 3);
      expect(r.nickname, 'kene');
    });

    test('损坏的存储内容降级为匿名', () async {
      SharedPreferences.setMockInitialValues({'kg.session': 'not-json'});
      final loaded = await KgSessionStore().load();
      expect(loaded.isLoggedIn, isFalse);
    });

    test('保存后可恢复，clear 后清空', () async {
      SharedPreferences.setMockInitialValues({});
      final store = KgSessionStore();
      await store.save(const KgSession(userid: '9', token: 'K'));
      expect((await store.load()).token, 'K');
      await store.clear();
      expect((await store.load()).isLoggedIn, isFalse);
    });
  });

  group('KgCookieJar', () {
    test('按域匹配并生成 Cookie 头', () {
      final jar = KgCookieJar()
        ..set('kugou.com', {'a': '1'})
        ..set('login-user.kugou.com', {'b': '2'});
      expect(jar.forHost('login-user.kugou.com'), {'a': '1', 'b': '2'});
      expect(jar.headerFor('login-user.kugou.com'), 'a=1; b=2');
      expect(jar.forHost('example.com'), isEmpty);
    });

    test('序列化往返', () {
      final jar = KgCookieJar()..set('kugou.com', {'a': '1'});
      final copy = KgCookieJar.fromJson(
          Map<String, dynamic>.from(jar.toJson()));
      expect(copy.forHost('kugou.com'), {'a': '1'});
    });
  });
}
