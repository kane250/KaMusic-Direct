import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kamusic/core/kg/kg_read_api.dart';
import 'package:kamusic/core/kg/kg_transport.dart';
import 'package:kamusic/models/music_models.dart';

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

  test('按音质挑直链：有权益时各档取各自的，不越档', () {
    final json = {
      'data': [
        {
          'quality': '128',
          'url': '',
          'info': {'bitrate': 128, 'extname': 'mp3', 'tracker_url': ['http://a/128.mp3']},
        },
        {
          'quality': '320',
          'url': 'http://a/320.mp3',
          'info': {'bitrate': 320, 'extname': 'mp3'},
        },
        {
          'quality': 'flac',
          'url': 'http://a/flac.flac',
          'info': {'bitrate': 941, 'extname': 'flac'},
        },
      ],
    };
    expect(KgReadApi.parseStreamUrlForQuality(json, AudioQuality.standard)!.bitrate, 128);
    expect(KgReadApi.parseStreamUrlForQuality(json, AudioQuality.high)!.url, 'http://a/320.mp3');
    expect(
      KgReadApi.parseStreamUrlForQuality(json, AudioQuality.lossless)!.url,
      'http://a/flac.flac',
    );
  });

  test('按音质挑直链：目标档无直链时降档，不向上串档', () {
    // 只有 128 带直链，正是账号无 VIP 时的真实形态（320/flac 只有元数据）。
    final json = {
      'data': [
        {
          'quality': '128',
          'url': '',
          'info': {'bitrate': 128, 'extname': 'mp3', 'tracker_url': ['http://a/128.mp3']},
        },
        {
          'quality': '320',
          'url': '',
          'info': {'bitrate': 320, 'extname': 'mp3', 'tracker_url': <String>[]},
        },
        {
          'quality': 'flac',
          'url': '',
          'info': {'bitrate': 941, 'extname': 'flac', 'tracker_url': <String>[]},
        },
      ],
    };
    final r = KgReadApi.parseStreamUrlForQuality(json, AudioQuality.lossless);
    expect(r!.url, 'http://a/128.mp3');
    expect(r.bitrate, 128);
  });

  test('按音质挑直链：目标档完全没有时才向上兜底', () {
    final json = {
      'data': [
        {
          'quality': '320',
          'url': 'http://a/320.mp3',
          'info': {'bitrate': 320, 'extname': 'mp3'},
        },
      ],
    };
    expect(
      KgReadApi.parseStreamUrlForQuality(json, AudioQuality.standard)!.url,
      'http://a/320.mp3',
    );
  });

  test('按音质挑直链：无候选返回 null', () {
    expect(KgReadApi.parseStreamUrlForQuality(const {}, AudioQuality.high), isNull);
    expect(
      KgReadApi.parseStreamUrlForQuality({
        'data': [
          {'quality': '128', 'url': '', 'info': {'tracker_url': <String>[]}},
        ],
      }, AudioQuality.high),
      isNull,
    );
  });

  test('非预期结构返回空列表', () {
    expect(KgReadApi.parseSearchSongs({'data': null}), isEmpty);
    expect(KgReadApi.parseSearchSongs(const {}), isEmpty);
  });



  test('歌单文件映射：id 取 fileid（删除曲目要用），名称去 .mp3', () {
    final songs = KgReadApi.parseListFileSongs([
      {
        'fileid': 1,
        'hash': 'FCF8C8A4C75DE77C68BFC0BDF1A4ADF1',
        'mixsongid': 331918792,
        'audio_id': 116653415,
        'name': '程响 - 时光洪流.mp3',
        'album_id': '47973221',
        'timelen': 251245,
        'cover': 'http://imge.kugou.com/stdmusic/{size}/a.jpg',
        'singerinfo': [
          {'name': '程响', 'id': '1'},
        ],
      },
      {'fileid': 2, 'name': '无 hash 条目'},
    ]);
    expect(songs.length, 1);
    expect(songs.single.id, '1');
    expect(songs.single.hash, 'FCF8C8A4C75DE77C68BFC0BDF1A4ADF1');
    expect(songs.single.title, '时光洪流');
    expect(songs.single.artist, '程响');
    expect(songs.single.albumAudioId, '331918792');
    expect(songs.single.duration, const Duration(milliseconds: 251245));
  });

  test('我的歌单映射：收藏歌单改用 list_create_gid 读曲目', () {
    final created = PlaylistSummary.fromKugouList({
      'listid': 2,
      'name': '我喜欢',
      'type': 0,
      'is_def': 2,
      'count': 278,
      'global_collection_id': 'collection_3_2155311076_2_0',
      'list_create_userid': 2155311076,
      'list_create_listid': 2,
      'list_create_gid': 'collection_3_2155311076_2_0',
    }, currentUserId: '2155311076');
    expect(created.id, '2');
    expect(created.sourceGlobalId, 'collection_3_2155311076_2_0');
    expect(created.isCreatedPlaylist, isTrue);

    final collected = PlaylistSummary.fromKugouList({
      'listid': 3,
      'name': '空灵鼓.越南鼓DJ混搭',
      'type': 1,
      'count': 124,
      'global_collection_id': 'collection_3_2155311076_3_0',
      'list_create_userid': 729974145,
      'list_create_listid': 53,
      'list_create_gid': 'collection_3_729974145_53_0',
    }, currentUserId: '2155311076');
    // 本地 listid=3 读不到曲目，必须用所有者的 gid
    expect(collected.id, 'collection_3_729974145_53_0');
    expect(collected.sourceListId, '53');
    expect(collected.creatorUserId, '729974145');
    expect(collected.isCreatedPlaylist, isFalse);
    expect(collected.isCollectedAlbum, isFalse);
  });

  test('私人FM：反馈参数进 body，song_list 可映射', () async {
    Map<String, dynamic>? captured;
    final client = MockClient((req) async {
      captured = jsonDecode(req.body) as Map<String, dynamic>;
      expect(req.url.path, '/v2/personal_recommend');
      expect(req.headers['x-router'], 'persnfm.service.kugou.com');
      return http.Response(
        jsonEncode({
          'status': 1,
          'data': {
            'song_list': [
              {
                'songname': '我期待的不是雪',
                'author_name': '范茹',
                'hash': '357639FF571B2950AEFEC5A281E32534',
                'mixsongid': '594096124',
                'album_id': '82889415',
                'time_length': 166,
              },
            ],
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = KgReadApi(
      identity: const KgIdentity(mid: 'mid1', userid: '123', token: 'tk'),
      client: client,
    );
    final json = await api.personalRecommend(hash: 'H1', songId: '99', playtime: 7);
    expect(captured, isNotNull);
    expect(captured!['action'], 'play');
    expect(captured!['platform'], 'android');
    expect(captured!['userid'], '123');
    expect(captured!['token'], 'tk');
    expect(captured!['hash'], 'H1');
    expect(captured!['songid'], '99');
    expect(captured!['playtime'], 7);
    expect((captured!['key'] as String).length, 32);
    final songs = (json['data']['song_list'] as List)
        .whereType<Map<String, dynamic>>()
        .map(Song.fromDaily)
        .toList();
    expect(songs.single.title, '我期待的不是雪');
    expect(songs.single.albumAudioId, '594096124');
    expect(songs.single.duration, const Duration(seconds: 166));
  });



  test('FmImage 直连字段转换（fmId/imgUrl100 → fmid/imgurl）', () {
    final image = FmImage.fromKugouFmInfo({
      'fmId': 430,
      'fmId2': null,
      'imgUrl100': 'http://imge.kugou.com/fmlogo/{size}/20220125132037763299.jpg',
      'imgUrl50': 'x.jpg',
      'fmtype': 2,
    });
    expect(image.fmid, '430');
    expect(image.fmtype, 2);
    expect(image.imageUrl, contains('/480/'));
  });

  test('新歌速递映射：fromTopSong 对齐直连 newsong_publish 字段', () {
    final song = Song.fromTopSong({
      'songname': '云上重山',
      'hash': '62F55DE27D3B3CD44AE4DB42E601FBB6',
      'hash_320': '70013751128E7652D094F4F15CDCA325',
      'audio_id': 1109315185,
      'album_audio_id': 997295982,
      'author_name': '张靓颖',
      'album_id': 218321380,
      'album_name': '云上重山',
      'timelength': 225000,
      'filename': '张靓颖 - 云上重山',
      'album_sizable_cover': 'http://imge.kugou.com/stdmusic/{size}/a.jpg',
    });
    expect(song.title, '云上重山');
    expect(song.artist, '张靓颖');
    expect(song.hash, '62F55DE27D3B3CD44AE4DB42E601FBB6');
    expect(song.albumAudioId, '997295982');
    expect(song.duration, const Duration(milliseconds: 225000));
    expect(song.coverUrl, contains('/480/'));
  });

  test('新碟映射：TopAlbumItem 对齐 mobile_newalbum_sp 字段', () {
    final album = TopAlbumItem.fromJson({
      'albumid': '37405859',
      'albumname': '刚好遇见你',
      'singerid': '9999',
      'singername': '李玉刚',
      'publishtime': '2026-01-01',
      'imgurl': 'http://imge.kugou.com/stdmusic/{size}/b.jpg',
    });
    expect(album.id, '37405859');
    expect(album.name, '刚好遇见你');
    expect(album.singerName, '李玉刚');
    expect(album.publishTime, '2026-01-01');
  });

  test('专辑商店映射与价格展示', () {
    final item = AlbumShopItem.fromJson({
      'album_name': 'WINDMILL',
      'singer_name': '某人',
      'media_id': 217090226,
      'topic_id': 88,
      'pic': 'http://imge.kugou.com/x.jpg',
      'price': 2600,
      'buy_num': 3,
    });
    expect(item.mediaId, 217090226);
    expect(item.priceText, '¥26');
    expect(item.singerName, '某人');
  });

  test('VIP 直连映射：su_vip_end_time 与 busi_type 推断', () {
    final info = UserVipInfo.fromKugouUnion({
      'userid': 2155311076,
      'is_vip': 0,
      'vip_type': 0,
      'vip_end_time': '',
      'su_vip_end_time': '',
      'busi_vip': [
        {'is_vip': 0, 'busi_type': '', 'product_type': '', 'vip_end_time': ''},
      ],
    });
    expect(info.userId, '2155311076');
    expect(info.isVip, 0);
    expect(info.hasActiveVip, isFalse);
    expect(info.displayLabel, '暂未开通 VIP');

    final active = UserVipInfo.fromKugouUnion({
      'userid': 1,
      'is_vip': 1,
      'vip_type': 6,
      'su_vip_end_time': '2027-01-01 00:00:00',
      'busi_vip': [
        {'is_vip': 1, 'busi_type': 'concept', 'product_type': 'concept', 'vip_end_time': '2027-02-01'},
      ],
    });
    expect(active.hasActiveVip, isTrue);
    expect(active.isSuperVip, isTrue);
    expect(active.hasActiveConceptVip, isTrue);
    expect(active.displayLabel, '豪华VIP');
  });

  test('每日推荐映射：日期格式化、hash/album_audio_id 与时长', () {
    final rec = DailyRecommend.fromKugouDirect({
      'creation_date': '20261209',
      'sub_title': '',
      'cover_img_url': 'http://imge.kugou.com/commendpic/a.jpg',
      'song_list': [
        {
          'songname': '有太多人',
          'author_name': '高进',
          'hash': 'CD6B00D250F76A48173892D4DBE8227E',
          'hash_128': 'CD6B00D250F76A48173892D4DBE8227E',
          'album_audio_id': '66065957',
          'album_id': '2713564',
          'album_name': '有太多人',
          'mixsongid': '66065957',
          'time_length': 293,
          'sizable_cover': 'http://imge.kugou.com/stdmusic/{size}/b.jpg',
        },
        {'songname': '无 hash 条目', 'author_name': '某人'},
      ],
    });
    expect(rec.title, '每日推荐 2026-12-09');
    expect(rec.songs.length, 1);
    expect(rec.songs.single.title, '有太多人');
    expect(rec.songs.single.artist, '高进');
    expect(rec.songs.single.hash, 'CD6B00D250F76A48173892D4DBE8227E');
    expect(rec.songs.single.albumAudioId, '66065957');
    expect(rec.songs.single.albumId, '2713564');
    expect(rec.songs.single.duration, const Duration(seconds: 293));
    expect(rec.songs.single.coverUrl, contains('/480/'));
  });
}
