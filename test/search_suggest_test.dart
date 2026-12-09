import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kamusic/core/api_client.dart';
import 'package:kamusic/core/kg/kg_device.dart';
import 'package:kamusic/core/kg/kg_direct_client.dart';
import 'package:kamusic/core/kg/kg_session.dart';
import 'package:kamusic/services/music_api.dart';

/// 构造一个按 URI 路由返回预设 JSON 的 ApiClient。
ApiClient clientWith(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(client: MockClient(handler));
}

http.Response jsonResponse(Object body) {
  return http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}


/// 直连门面 mock（suggest 用，官方响应 {status, data{...}}）。
void installSuggestDirect(Future<http.Response> Function(http.Request) handler) {
  KgDirectClient.instance.debugInstall(
    client: MockClient(handler),
    device: const KgDevice(mid: 'mid1', uuid: 'uuid1', dfid: '-'),
    session: const KgSession(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('searchSuggest', () {
    test('读取主分组 RecordDatas 里的 HintInfo', () async {
      installSuggestDirect((request) async {
          expect(request.url.path, '/v2/getSearchTip');
          expect(request.url.queryParameters['keyword'], '周杰伦');
          return jsonResponse({
            'status': 1,
            'data': [
              {
                'RecordDatas': [
                  {'HintInfo': '周杰伦'},
                  {'HintInfo': '周杰伦 晴天'},
                  {'HintInfo': '周杰伦 稻香'},
                ],
              },
              {
                'LableName': 'MV',
                'RecordDatas': [
                  {'HintInfo': '周杰伦 - 晴天'},
                ],
              },
            ],
          });
      });
      final api = MusicApi(clientWith((_) async => jsonResponse({})));

      final hints = await api.searchSuggest('周杰伦');
      expect(hints, ['周杰伦', '周杰伦 晴天', '周杰伦 稻香']);
      // 次级分组（MV/专辑）不混入联想词
      expect(hints.any((hint) => hint.contains(' - ')), isFalse);
    });

    test('主分组为空时回退到其它分组', () async {
      installSuggestDirect((request) async {
          return jsonResponse({
            'status': 1,
            'data': [
              {'RecordDatas': []},
              {
                'RecordDatas': [
                  {'HintInfo': '七里香'},
                ],
              },
            ],
          });
      });
      final api = MusicApi(clientWith((_) async => jsonResponse({})));

      expect(await api.searchSuggest('七里'), ['七里香']);
    });

    test('官方无匹配分组时返回空列表', () async {
      installSuggestDirect((request) async {
        return jsonResponse({'status': 1, 'data': []});
      });
      final api = MusicApi(clientWith((_) async => jsonResponse({})));

      expect(await api.searchSuggest('青花'), isEmpty);
    });

    test('返回空结构时不抛异常', () async {
      installSuggestDirect((request) async => jsonResponse({}));
      final api = MusicApi(
        clientWith((request) async => jsonResponse({})),
      );
      expect(await api.searchSuggest('任意'), isEmpty);
    });
  });

  group('albumSongs 分页上限', () {
    /// 直连 mock：/kmr/v1/audio_group/author 分页 + privilege/lite 补查。
    /// 官方接口 pagesize > 50 返回空数组（服务端真实行为）。
    void installAlbumDirect(
      List<String> names,
      List<int> requestedPages, {
      bool privilegeFails = false,
    }) {
      KgDirectClient.instance.debugInstall(
        client: MockClient((request) async {
          final path = request.url.path;
          if (path.contains('get_res_privilege')) {
            if (privilegeFails) {
              return http.Response('not found', 404);
            }
            final body = jsonDecode(request.body) as Map;
            final resource = (body['resource'] as List).first as Map;
            final hash = resource['hash'] as String;
            return jsonResponse({
              'status': 1,
              'data': [
                {'hash': hash, 'album_audio_id': '32144417'},
              ],
            });
          }
          expect(path, '/v1/album_audio/lite');
          final body = jsonDecode(request.body) as Map;
          final size = (body['pagesize'] as num).toInt();
          final page = (body['page'] as num).toInt();
          requestedPages.add(size);
          if (size > 50) {
            return jsonResponse({'status': 1, 'data': <Map<String, dynamic>>[]});
          }
          final start = (page - 1) * size;
          final slice = names.skip(start).take(size).toList();
          return jsonResponse({
            'status': 1,
            'data': [
              for (final name in slice)
                {
                  'base': {'audio_name': name, 'author_name': '测试歌手'},
                  'audio_info': {'hash': 'HASH_$name', 'duration': 180000},
                  'album_info': {'album_name': '测试专辑'},
                },
            ],
          });
        }),
        device: const KgDevice(mid: 'mid1', uuid: 'uuid1', dfid: '-'),
        session: const KgSession(),
      );
    }

    test('大页请求自动拆成 50 首一页并聚合', () async {
      final names = [for (var i = 0; i < 120; i++) '歌曲$i'];
      final requested = <int>[];
      installAlbumDirect(names, requested);
      final api = MusicApi(clientWith((_) async => jsonResponse({})));

      final songs = await api.albumSongs('1', pageSize: 5000);

      expect(songs.length, 120);
      expect(songs.first.title, '歌曲0');
      expect(songs.last.title, '歌曲119');
      // 所有请求的 pagesize 都被压到服务端上限以内
      expect(requested.every((size) => size <= 50), isTrue);
    });

    test('单页请求直接透传不额外聚合', () async {
      final requested = <int>[];
      installAlbumDirect(['甲', '乙'], requested);
      final api = MusicApi(clientWith((_) async => jsonResponse({})));

      final songs = await api.albumSongs('1', pageSize: 30);

      expect(songs.map((song) => song.title), ['甲', '乙']);
      expect(requested, [30]);
    });

    test('用 privilege/lite 补上数字 album_audio_id', () async {
      installAlbumDirect(['甲'], []);
      final api = MusicApi(clientWith((_) async => jsonResponse({})));

      final songs = await api.albumSongs('1', pageSize: 30);

      expect(songs.single.albumAudioId, '32144417');
      expect(songs.single.hasNumericAlbumAudioId, isTrue);
    });

    test('补查失败时保持原样，播放侧可退回 hash-only', () async {
      installAlbumDirect(['甲'], [], privilegeFails: true);
      final api = MusicApi(clientWith((_) async => jsonResponse({})));

      final songs = await api.albumSongs('1', pageSize: 30);

      expect(songs.single.albumAudioId, isNull);
      expect(songs.single.hasNumericAlbumAudioId, isFalse);
    });
  });
}
