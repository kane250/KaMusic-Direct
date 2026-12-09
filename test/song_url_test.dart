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

  group('MusicApi.songUrl', () {
    Map<String, dynamic> installRecording() {
      String? lastBody;
      var lastPath = '';
      // ignore: avoid_catches_without_on_clauses
      KgDirectClient.instance.debugInstall(
        client: MockClient((request) async {
          lastPath = request.url.path;
          lastBody = request.body;
          return http.Response(
            jsonEncode({
              'status': 1,
              'data': [
                {
                  'hash': 'X',
                  'url': ['https://example.com/song.mp3'],
                  'bitrate': 128,
                },
              ],
              'error_code': 0,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        device: const KgDevice(mid: 'mid1', uuid: 'uuid1', dfid: '-'),
        session: const KgSession(),
      );
      return {
        'body': () => lastBody,
        'path': () => lastPath,
      };
    }

    test('合法数字 albumAudioId 传给直连取流接口', () async {
      final rec = installRecording();
      final api = MusicApi(ApiClient(client: MockClient((_) async => http.Response('{}', 200))));

      await api.songUrl(
        const Song(
          id: 'HASH_SEARCH',
          title: '搜索歌曲',
          artist: '测试歌手',
          hash: 'HASH_SEARCH',
          albumId: '12345',
          albumAudioId: '800050863',
        ),
      );

      expect(rec['path'](), contains('priv_url'));
      expect(rec['body'](), contains('800050863'));
    });

    test('直连失败时向上抛错（不回退中转）', () async {
      KgDirectClient.instance.debugInstall(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({'status': 0, 'error_code': 20020, 'data': null}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        device: const KgDevice(mid: 'mid1', uuid: 'uuid1', dfid: '-'),
        session: const KgSession(),
      );
      final api = MusicApi(ApiClient(client: MockClient((_) async => http.Response('{}', 200))));

      await expectLater(
        api.songUrl(
          const Song(
            id: 'HASH_ALBUM',
            title: '专辑歌曲',
            artist: '测试歌手',
            hash: 'HASH_ALBUM',
            albumId: '163970508',
          ),
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
