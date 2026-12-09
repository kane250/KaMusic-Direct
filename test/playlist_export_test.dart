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
import 'package:kamusic/services/playlist_export.dart';

void _installDirect(http.Client client) {
  KgDirectClient.instance.debugInstall(
    client: client,
    device: const KgDevice(mid: 'mid1', uuid: 'uuid1', dfid: '-'),
    session: const KgSession(),
  );
}

Map<String, Object> _pageBody(http.Request request) =>
    Map<String, Object>.from(jsonDecode(request.body) as Map);

http.Response _response(Map<String, Object> data) => http.Response(
  jsonEncode(data),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// 官方直连响应统一是 {status, error_code, data{...}}。
http.Response _kgResponse([Map<String, Object> data = const {}]) =>
    _response({'status': 1, 'error_code': 0, 'data': data});

void main() {
  test(
    'TXT contains every row in source order across playlist pages',
    () async {
      final pages = <int>[];
      _installDirect(
        MockClient((request) async {
          expect(request.url.path, '/v4/get_list_all_file');
          final body = _pageBody(request);
          expect(body['listid'], 'test-list');
          final page = (body['page'] as num).toInt();
          final pageSize = (body['pagesize'] as num).toInt();
          pages.add(page);
            final offset = (page - 1) * pageSize;
            final length = (521 - offset).clamp(0, pageSize);
            return _kgResponse({
              'count': 521,
              'begin_idx': offset,
              if (page == 1) 'info': {'list_ver': 109},
              'songs': [
                for (var index = offset; index < offset + length; index++)
                  {
                    'hash': index == 200 ? '' : 'SAME-HASH',
                    'name': '歌曲 ${521 - index}',
                    'singerinfo': [
                      {'id': 1, 'name': '歌手'},
                    ],
                    'timelen': 145815,
                  },
              ],
            });
          }),
      );
      final api = MusicApi(
        ApiClient(client: MockClient((_) async => _response({}))),
      );

      final songs = await api.playlistSongsForExport('test-list');
      final rows = const LineSplitter().convert(
        utf8.decode(encodePlaylistExport(songs)),
      );

      expect(pages, [1, 2, 3, 1]);
      expect(rows, hasLength(522));
      expect(rows[1], '1\t歌曲 521\t歌手\t02:25.815');
      expect(rows[201], '201\t歌曲 321\t歌手\t02:25.815');
      expect(rows.last, '521\t歌曲 1\t歌手\t02:25.815');
    },
  );

  test(
    'a same-sized playlist edit prevents exporting mixed versions',
    () async {
      _installDirect(
        MockClient((request) async {
          final body = _pageBody(request);
          final page = (body['page'] as num).toInt();
          final pageSize = (body['pagesize'] as num).toInt();
          final count = pageSize == 1 || page == 2 ? 1 : 200;
          return _kgResponse({
            'count': 201,
            'begin_idx': (page - 1) * pageSize,
            if (page == 1) 'info': {'list_ver': pageSize == 1 ? 2 : 1},
            'songs': [
              for (var index = 0; index < count; index++)
                {'name': 'Song $index'},
            ],
          });
        }),
      );
      final api = MusicApi(
        ApiClient(client: MockClient((_) async => _response({}))),
      );

      await expectLater(
        api.playlistSongsForExport('test-list'),
        throwsA(isA<ApiException>()),
      );
    },
  );

  test('a single page with a version needs only one request', () async {
    var requests = 0;
    _installDirect(
      MockClient((request) async {
        requests++;
        return _kgResponse({
          'count': 1,
          'info': {'list_ver': 1},
          'songs': [
            {'name': 'Song'},
          ],
        });
      }),
    );
    final api = MusicApi(
      ApiClient(client: MockClient((_) async => _response({}))),
    );

    final songs = await api.playlistSongsForExport('test-list');

    expect(songs.single.title, 'Song');
    expect(requests, 1);
  });

  test('an incomplete response does not produce a partial backup', () async {
    _installDirect(
      MockClient((request) async {
        final body = _pageBody(request);
        final first = (body['page'] as num).toInt() == 1;
        return _kgResponse({
          'count': 2,
          'begin_idx': first ? 0 : 1,
          'songs': [
            if (first) {'name': '已加载的歌曲'},
          ],
        });
      }),
    );
    final api = MusicApi(
      ApiClient(client: MockClient((_) async => _response({}))),
    );

    await expectLater(
      api.playlistSongsForExport('test-list'),
      throwsA(isA<ApiException>()),
    );
  });

  test('tabs and line breaks in titles do not split tracks in the TXT', () {
    final text = utf8.decode(
      encodePlaylistExport([
        const Song(
          id: '1',
          hash: 'HASH',
          title: 'A\tB\nC\\D',
          artist: '歌手',
          duration: Duration(hours: 1, milliseconds: 2345),
        ),
        const Song(id: '2', hash: 'NEXT', title: '尾曲', artist: '艺人'),
      ]),
    );

    expect(const LineSplitter().convert(text), [
      '序号\t歌名\t歌手\t时长',
      '1\t${r'A\tB\nC\\D'}\t歌手\t1:00:02.345',
      '2\t尾曲\t艺人\t--:--',
    ]);
  });
}
