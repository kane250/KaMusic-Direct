import 'package:flutter_test/flutter_test.dart';
import 'package:kamusic/core/kg/kg_read_api.dart';
import 'package:kamusic/core/kg/kg_transport.dart';

void main() {
  test('搜索映射：取 OriSongName、跳过无 FileHash 条目', () {
    final songs = KgReadApi.parseSearchSongs({
      'status': 1,
      'data': {
        'lists': [
          {
            'FileName': '周杰伦 - 晴天',
            'OriSongName': '晴天',
            'SingerName': '周杰伦',
            'FileHash': 'B3A52A7A958BF0AED0EBFBA2E9A818B7',
            'AlbumID': 123,
            'Duration': 269,
          },
          {'FileName': '无标题', 'SingerName': '某人'},
          {
            'FileName': '某某 - 另一首',
            'SingerName': '某某',
            'FileHash': 'HASH2',
          },
        ],
      },
    });
    expect(songs.length, 2);
    expect(songs.first.title, '晴天');
    expect(songs.first.artist, '周杰伦');
    expect(songs.first.duration, const Duration(seconds: 269));
    expect(songs.first.albumId, '123');
    // 无 OriSongName 时用 FileName 的破折号后半段
    expect(songs.last.title, '另一首');
  });

  test('歌词：hash 与 keyword 都为空时短路返回', () async {
    final api = KgReadApi(identity: const KgIdentity(mid: 'm'));
    expect(await api.lyric(), '');
  });

  test('kmr 歌曲映射：从 audio_info 取 hash 与时长', () {
    final songs = KgReadApi.parseKmrSongs([
      {
        'songname': '白日梦醒',
        'author_name': '周太初',
        'album_id': '111',
        'album_audio_id': '222',
        'album_info': {'cover': 'http://imge.kugou.com/{size}/a.jpg'},
        'audio_info': {'hash_flac': '', 'hash_320': 'ABC123', 'duration_320': 245},
      },
      {'songname': '缺 hash'},
    ]);
    expect(songs.length, 1);
    expect(songs.first.title, '白日梦醒');
    expect(songs.first.hash, 'ABC123');
    expect(songs.first.duration, const Duration(seconds: 245));
    expect(songs.first.coverUrl, contains('/400/'));
  });

  test('专辑曲目映射：base/audio_info/authors 嵌套', () {
    final songs = KgReadApi.parseKmrSongs([
      {
        'base': {'audio_name': '晴天', 'author_name': '周杰伦', 'album_id': 966846, 'album_audio_id': 20505418},
        'audio_info': {'hash': 'H1', 'duration_320': 269},
        'authors': [{'author_name': '周杰伦', 'author_id': 3520}],
      },
    ]);
    expect(songs.single.title, '晴天');
    expect(songs.single.artist, '周杰伦');
    expect(songs.single.hash, 'H1');
    expect(songs.single.albumId, '966846');
    expect(songs.single.duration, const Duration(seconds: 269));
  });

  test('直链解析：优先 url，其次 tracker_url，取最高码率', () {
    final r = KgReadApi.parseStreamUrl({
      'status': 1,
      'data': [
        {
          'url': '',
          'info': {'bitrate': 128, 'tracker_url': ['http://a/128.mp3', 'http://b/128.mp3']},
        },
        {
          'url': 'http://c/320.mp3',
          'info': {'bitrate': 320, 'tracker_url': <String>[]},
        },
      ],
    });
    expect(r, isNotNull);
    expect(r!.url, 'http://c/320.mp3');
    expect(r.bitrate, 320);
  });

  test('直链解析：无可用地址返回 null', () {
    expect(KgReadApi.parseStreamUrl({'data': [{'info': {'tracker_url': <String>[]}}]}), isNull);
    expect(KgReadApi.parseStreamUrl(const {}), isNull);
  });

  test('非预期结构返回空列表', () {
    expect(KgReadApi.parseSearchSongs({'data': null}), isEmpty);
    expect(KgReadApi.parseSearchSongs(const {}), isEmpty);
  });
}
