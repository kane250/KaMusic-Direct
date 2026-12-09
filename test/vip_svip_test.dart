import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kamusic/core/api_client.dart';
import 'package:kamusic/core/kg/kg_device.dart';
import 'package:kamusic/core/kg/kg_direct_client.dart';
import 'package:kamusic/core/kg/kg_session.dart';
import 'package:kamusic/models/music_models.dart';
import 'package:kamusic/services/music_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const device = KgDevice(mid: 'mid1', uuid: 'uuid1', dfid: '-');
  final emptyApi = MusicApi(ApiClient(client: MockClient((_) async => http.Response('{}', 200))));

  group('svip / tvip 查询', () {
    test('get_union_vip 必须带 product_type=svip，否则看不到 svip', () async {
      Uri? lastUri;
      KgDirectClient.instance.debugInstall(
        client: MockClient((request) async {
          lastUri = request.url;
          return http.Response(
            jsonEncode({
              'status': 1,
              'error_code': 0,
              'data': {
                'is_vip': 0,
                'vip_type': 0,
                'busi_vip': [
                  {
                    'busi_type': 'concept',
                    'product_type': 'svip',
                    'is_vip': 1,
                    'vip_begin_time': '2026-12-09 16:17:55',
                    'vip_end_time': '2026-12-10 17:17:55',
                  },
                  {
                    'busi_type': 'concept',
                    'product_type': 'tvip',
                    'is_vip': 1,
                    'vip_begin_time': '2026-12-09 16:40:51',
                    'vip_end_time': '2026-12-10 16:40:51',
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        device: device,
        session: const KgSession(),
      );

      final info = await emptyApi.vipDetail();

      expect(lastUri, isNotNull);
      expect(lastUri!.path, contains('get_union_vip'));
      expect(lastUri!.queryParameters['busi_type'], 'concept');
      expect(lastUri!.queryParameters['product_type'], 'svip');
      expect(lastUri!.queryParameters['opt_product_types'], 'dvip,qvip');

      expect(info.busiVip.length, 2);
      expect(info.hasActiveSuperVip, isTrue);
      expect(info.hasActiveConceptVip, isTrue);
      expect(info.displayLabel, '豪华VIP');
    });
  });

  group('听歌升级奖励', () {
    test('解析 data.recharge_hours 为可提示的时长', () {
      final result = UpgradeVipResult.fromJson({
        'status': 1,
        'error_code': 0,
        'data': {'recharge_hours': 21},
      });
      expect(result.status, 1);
      expect(result.rechargeHours, 21);
    });

    test('无 data 时不炸，时长为空', () {
      final result = UpgradeVipResult.fromJson({
        'status': 0,
        'error_code': 131001,
        'data': '',
      });
      expect(result.errorCode, 131001);
      expect(result.rechargeHours, isNull);
    });

    test('直连 upgradeVipReward 把 kugouid/ad_type 带上并回传时长', () async {
      Uri? lastUri;
      KgDirectClient.instance.debugInstall(
        client: MockClient((request) async {
          lastUri = request.url;
          return http.Response(
            jsonEncode({
              'status': 1,
              'error_code': 0,
              'data': {'recharge_hours': 21},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        device: device,
        session: const KgSession(userid: '2640576573', token: 'tok'),
      );

      final result = await emptyApi.upgradeVipReward();

      expect(lastUri!.path, contains('upgrade_vip_reward'));
      expect(lastUri!.queryParameters['kugouid'], '2640576573');
      expect(lastUri!.queryParameters['ad_type'], '1');
      expect(result.status, 1);
      expect(result.rechargeHours, 21);
    });
  });
}
