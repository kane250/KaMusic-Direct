import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/music_models.dart';
import 'kg_config.dart';
import 'kg_crypto.dart';
import 'kg_login.dart';
import 'kg_signer.dart';
import 'kg_transport.dart';

/// 单端点描述。
class KgEndpoint {
  const KgEndpoint(this.host, this.path, {this.router = '', this.requiresLogin = false});
  final String host;
  final String path;
  final String router;
  final bool requiresLogin;
}

/// 只读端点表（S4）。仅收录已实测的条目；其余端点待逐个验证后加入。
class KgEndpoints {
  KgEndpoints._();
  static const searchSong =
      KgEndpoint(KgConfig.hostSearch, '/v3/search/song');
  static const searchHot = KgEndpoint(KgConfig.hostGateway, '/api/v3/search/hot_tab',
      router: 'msearch.kugou.com');
  static const searchComplex =
      KgEndpoint('https://complexsearch.kugou.com', '/v6/search/complex');
  static const songClimax = KgEndpoint(
      'https://expendablekmrcdn.kugou.com', '/v1/audio_climax/audio');
  static const similarLists = KgEndpoint(
      KgConfig.hostGateway, '/pubsongs/v1/kmr_get_similar_lists');
  static const albumInfo = KgEndpoint(
      'https://openapi.kugou.com', '/kmr/v2/albums',
      router: 'openapi.kugou.com');
  static const searchSuggest = KgEndpoint(KgConfig.hostGateway, '/v2/getSearchTip',
      router: 'searchtip.kugou.com');
  static const lyricSearch = KgEndpoint(KgConfig.hostLyrics, '/v1/search');
  static const lyricLegacySearch = KgEndpoint(KgConfig.hostLyrics, '/search');
  static const lyricDownload = KgEndpoint(KgConfig.hostLyrics, '/download');
  static const rankList = KgEndpoint(KgConfig.hostGateway, '/ocean/v6/rank/list');
  static const rankAudio = KgEndpoint(KgConfig.hostGateway, '/openapi/kmr/v2/rank/audio');
  static const vipDetail = KgEndpoint('https://kugouvip.kugou.com', '/v1/get_union_vip');
  static const userInfo = KgEndpoint(KgConfig.hostGateway, '/v3/get_my_info');
  static const dailyRecommend =
      KgEndpoint(KgConfig.hostGateway, '/everyday_song_recommend');
  static const personalRecommend = KgEndpoint(
      KgConfig.hostGateway, '/v2/personal_recommend',
      router: 'persnfm.service.kugou.com');
  static const cloudList = KgEndpoint('https://mcloudservice.kugou.com', '/v1/get_list');
  static const cloudSongUrl =
      KgEndpoint(KgConfig.hostGateway, '/bsstrackercdngz/v2/query_musicclound_url');
  static const addSongs = KgEndpoint(
      KgConfig.hostGateway, '/v6/add_song',
      router: 'cloudlist.service.kugou.com');
  static const deleteSongs = KgEndpoint(
      KgConfig.hostGateway, '/v4/delete_songs',
      router: 'cloudlist.service.kugou.com');
  static const addList = KgEndpoint(
      KgConfig.hostGateway, '/v5/add_list',
      router: 'cloudlist.service.kugou.com');
  static const deleteList = KgEndpoint(KgConfig.hostGateway, '/v2/delete_list',
      router: 'cloudlist.service.kugou.com');
  static const specialRecommend = KgEndpoint(
      KgConfig.hostGateway, '/v2/special_recommend',
      router: 'specialrec.service.kugou.com');
  static const newSongPublish = KgEndpoint(
      KgConfig.hostGateway, '/musicadservice/container/v1/newsong_publish');
  static const singleCardRecommend = KgEndpoint(
      KgConfig.hostGateway, '/singlecardrec.service/v1/single_card_recommend');
  static const mobileNewAlbum = KgEndpoint(
      KgConfig.hostGateway, '/musicadservice/v1/mobile_newalbum_sp');
  static const albumShopClassify = KgEndpoint(
      KgConfig.hostGateway, '/zhuanjidata/v3/album_shop_v2/get_classify_data');
  static const fmRcmdList =
      KgEndpoint(KgConfig.hostGateway, '/v1/rcmd_list', router: 'fm.service.kugou.com');
  static const fmClassSong = KgEndpoint(
      KgConfig.hostGateway, '/v1/class_fm_song', router: 'fm.service.kugou.com');
  static const fmSongListOffset = KgEndpoint(
      KgConfig.hostGateway, '/v1/app_song_list_offset', router: 'fm.service.kugou.com');
  static const fmInfo =
      KgEndpoint(KgConfig.hostGateway, '/v1/fm_info', router: 'fm.service.kugou.com');
  // ---------------- 决策②补齐：歌手页 / youth / 听歌上报 / 继续播放 ----------------
  static const authorDetail = KgEndpoint(
      'https://openapi.kugou.com', '/kmr/v3/author',
      router: 'openapi.kugou.com');
  static const authorAudios = KgEndpoint(
      'https://openapi.kugou.com', '/kmr/v1/audio_group/author',
      router: 'openapi.kugou.com');
  static const youthOneDayVip =
      KgEndpoint(KgConfig.hostGateway, '/youth/v1/recharge/receive_vip_listen_song');
  static const youthUpgradeVip =
      KgEndpoint(KgConfig.hostGateway, '/youth/v1/listen_song/upgrade_vip_reward');
  static const youthMonthRecord =
      KgEndpoint(KgConfig.hostGateway, '/youth/v1/activity/get_month_vip_record');
  static const gradeInfo =
      KgEndpoint('http://userinfo.user.kugou.com', '/v2/get_grade_info');
  static const latestListenSongs =
      KgEndpoint(KgConfig.hostGateway, '/playque/devque/v1/get_latest_songs');
  static const listAllFile = KgEndpoint(KgConfig.hostGateway, '/v4/get_list_all_file');
  static const userPlaylists = KgEndpoint(KgConfig.hostGateway, '/v7/get_all_list');
  static const claimDailyVip = KgEndpoint(
      KgConfig.hostGateway, '/youth/v1/recharge/receive_vip_listen_song');
  static const playUrlV6 = KgEndpoint('http://tracker.kugou.com', '/v6/priv_url');
  static const privilegeLite =
      KgEndpoint(KgConfig.hostGateway, '/v2/get_res_privilege/lite', router: 'media.store.kugou.com');
  static const playUrlV5 =
      KgEndpoint(KgConfig.hostGateway, '/v5/url', router: 'trackercdn.kugou.com');
  static const albumSongs =
      KgEndpoint(KgConfig.hostGateway, '/v1/album_audio/lite', router: 'openapi.kugou.com');
  static const artistDetail =
      KgEndpoint(KgConfig.hostGateway, '/kmr/v3/author', router: 'openapi.kugou.com');
  static const sheetHot =
      KgEndpoint(KgConfig.hostGateway, '/miniyueku/v1/opern_square/get_home_hot_opern');
  static const sheetDetail = KgEndpoint('https://miniyueku.kugou.com', '/v1/opern/detail');
  static const sheetList = KgEndpoint(KgConfig.hostGateway, '/miniyueku/v1/opern/list');
  static const playlistSongs =
      KgEndpoint(KgConfig.hostGateway, '/pubsongs/v2/get_other_list_file_nofilt');
}

/// 匿名只读接口（S4-A：搜索族）。
class KgReadApi {
  KgReadApi({required this.identity, http.Client? client})
      : _client = client ?? http.Client();

  final KgIdentity identity;
  final http.Client _client;

  /// 搜索歌曲。
  Future<List<Song>> searchSongs(
    String keyword, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _get(KgEndpoints.searchSong, {
      'keyword': keyword,
      'page': '$page',
      'pagesize': '$pageSize',
    });
    return parseSearchSongs(json);
  }

  /// 热搜分组（原始结构，供 UI 层按需取用）。
  Future<Map<String, dynamic>> searchHot() =>
      _get(KgEndpoints.searchHot, const {'navid': '1', 'plat': '2'});

  /// 复合搜索（complexsearch，分组返回 song/album/author 等）。
  Future<Map<String, dynamic>> searchComplex(String keyword,
      {int page = 1, int pageSize = 30}) {
    return _get(KgEndpoints.searchComplex, {
      'platform': 'AndroidFilter',
      'keyword': keyword,
      'page': '$page',
      'pagesize': '$pageSize',
      'cursor': '0',
    });
  }

  /// 相似歌单（pubsongs kmr_get_similar_lists，按 global_collection_id）。
  Future<Map<String, dynamic>> similarLists(String globalCollectionId) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    return _post(KgEndpoints.similarLists, {
      'appid': '${identity.appid}',
      'clientver': '${identity.clientver}',
      'clienttime': now,
      'key': loginKey,
      'userid': identity.userid,
      'ugc': 1,
      'show_list': 1,
      'need_songs': 1,
      'ids': [
        {'global_collection_id': globalCollectionId},
      ],
    });
  }

  /// 单曲高潮片段（expendablekmrcdn，GET 查询参数带 data 数组）。
  Future<Map<String, dynamic>> songClimax(String hash) {
    return _get(KgEndpoints.songClimax, {
      'data': '[{"hash":"$hash"}]',
    });
  }

  /// 专辑详情（openapi /kmr/v2/albums，kg-tid=255）。
  Future<Map<String, dynamic>> albumInfo(String albumId) => _post(
        KgEndpoints.albumInfo,
        {
          'data': [
            {'album_id': albumId},
          ],
          'is_buy': 0,
          'fields':
              'album_id,album_name,publish_date,sizable_cover,intro,language,is_publish,heat,type,quality,authors,exclusive,author_name,trans_param',
        },
        extraHeaders: const {'kg-tid': '255'},
      );

  /// 搜索联想词。
  /// 搜索联想词：只取主分组；主分组为空时回退其它分组（MV/专辑
  /// 分组带「歌手 - 专辑」这类内容，混进搜索框会很吵）。
  Future<List<String>> searchSuggest(String keyword) async {
    final json = await _get(KgEndpoints.searchSuggest, {'keyword': keyword});
    final list = json['data'];
    if (list is! List) return const [];

    List<String> readGroup(Object? group) {
      final records = group is Map ? group['RecordDatas'] : null;
      if (records is! List) return const [];
      return [
        for (final r in records.whereType<Map>())
          if ('${r['HintInfo'] ?? ''}'.isNotEmpty) '${r['HintInfo']}',
      ];
    }

    final groups = list.whereType<Map>().toList();
    if (groups.isEmpty) return const [];
    final primary = readGroup(groups.first);
    if (primary.isNotEmpty) {
      return primary.toSet().toList();
    }
    return groups.skip(1).expand(readGroup).toSet().toList();
  }

  /// 取歌词文本：先按 hash 搜候选，再下载；krc 自动解码为 LRC 风格文本。
  ///
  /// [hash] 与 [keyword] 至少给一个；两者都空时返回空串。
  Future<String> lyric({String hash = '', String keyword = ''}) async {
    if (hash.isEmpty && keyword.isEmpty) return '';
    var json = await _get(KgEndpoints.lyricSearch, {
      'appid': '${KgConfig.appidLite}',
      'clientver': '${KgConfig.clientverLite}',
      'duration': '0',
      'hash': hash,
      'keyword': keyword,
      'lrctxt': '1',
      'man': 'no',
    });
    var candidates = json['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      // 直连 IP 可能被风控返回空，回退老接口（结构一致）。
      json = await _get(KgEndpoints.lyricLegacySearch, {
        'ver': '1',
        'man': 'yes',
        'client': 'pc',
        'duration': '0',
        'hash': hash,
        'keyword': keyword,
      });
      candidates = json['candidates'];
    }
    if (candidates is! List || candidates.isEmpty) return '';
    final first = candidates.whereType<Map>().firstOrNull;
    final id = '${first?['id'] ?? ''}';
    final accesskey = '${first?['accesskey'] ?? ''}';
    if (id.isEmpty) return '';
    final dl = await _get(KgEndpoints.lyricDownload, {
      'ver': '1',
      'client': 'android',
      'id': id,
      'accesskey': accesskey,
      'fmt': 'krc',
      'charset': 'utf8',
    });
    final content = '${dl['content'] ?? ''}';
    if (content.isEmpty) return '';
    return KgCrypto.krcDecode(content);
  }

  /// 榜单列表（parentid=0 的顶级榜）。
  Future<List<RankBoard>> rankList({bool withSong = true}) async {
    final json = await _get(KgEndpoints.rankList, {
      'plat': '2',
      'withsong': withSong ? '1' : '0',
      'parentid': '0',
    });
    final data = json['data'];
    final info = data is Map ? data['info'] : null;
    if (info is! List) return const [];
    return [
      for (final item in info.whereType<Map>())
        if ('${item['rankid'] ?? ''}'.isNotEmpty)
          RankBoard(
            id: '${item['rankid']}',
            name: '${item['rankname'] ?? ''}',
            coverUrl: _fixImg('${item['img_9'] ?? item['album_img_9'] ?? ''}'),
            classify: (item['classify'] as num?)?.toInt() ?? 0,
          ),
    ];
  }

  /// 榜单曲目（需 rank_id；kg-tid 头由服务端用于榜单埋点）。
  Future<List<Song>> rankSongs(
    String rankId, {
    int page = 1,
    int pageSize = 30,
    int rankCid = 0,
  }) async {
    final req = KgRequestBuilder.build(
      baseUrl: KgEndpoints.rankAudio.host,
      path: KgEndpoints.rankAudio.path,
      identity: identity,
      body: jsonEncode({
        'filter_original_remarks': 1,
        'area_code': 1,
        'pagesize': pageSize,
        'rank_cid': rankCid,
        'type': 1,
        'page': page,
        'rank_id': int.tryParse(rankId) ?? rankId,
      }),
    );
    final res = await _client
        .post(req.uri, headers: {...req.headers, 'kg-tid': '369'}, body: req.body)
        .timeout(KgConfig.requestTimeout);
    if (res.statusCode != 200) throw StateError('HTTP ${res.statusCode} rank/audio');
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) throw StateError('rank/audio 响应异常');
    final data = json['data'];
    final songs = data is Map ? data['songlist'] ?? data['songs'] ?? data['info'] : null;
    if (songs is! List) return const [];
    return parseKmrSongs(songs);
  }

  /// 热门歌单广场（Web 签名），用于拿真实歌单 id。
  Future<List<Map<String, dynamic>>> sheetHot({int opernType = 1}) async {
    final json = await _get(KgEndpoints.sheetHot, {
      'srcappid': '2919',
      'opern_type': '$opernType',
    }, salt: KgConfig.saltWeb);
    final data = json['data'];
    final list = data is Map ? data['list'] ?? data['info'] : data;
    if (list is! List) return const [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// 歌单详情（miniyueku）。
  Future<Map<String, dynamic>> playlistDetail(String id, {String source = '1'}) =>
      _get(KgEndpoints.sheetDetail, {'id': id, 'source': source});

  /// 由歌曲 album_audio_id 找相关歌单（用于取真实歌单 id）。
  Future<List<Map<String, dynamic>>> sheetList(String albumAudioId,
      {int page = 1, int pageSize = 20}) async {
    final json = await _get(KgEndpoints.sheetList, {
      'album_audio_id': albumAudioId,
      'opern_type': '0',
      'page': '$page',
      'pagesize': '$pageSize',
    });
    final data = json['data'];
    final list = data is Map ? data['list'] ?? data['info'] : data;
    if (list is! List) return const [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// 歌单曲目。[beginIndex] 是起始索引，不是页码。
  Future<List<Song>> playlistSongs(String globalCollectionId,
      {int beginIndex = 0, int pageSize = 30}) async {
    final json = await playlistSongsRaw(
      globalCollectionId,
      beginIndex: beginIndex,
      pageSize: pageSize,
    );
    final data = json['data'];
    final list = data is Map ? data['songs'] ?? data['info'] ?? data['list'] : data;
    if (list is! List) return const [];
    return parseListFileSongs(list);
  }

  /// 歌单曲目原始响应（导出等需要 count/begin_idx 的场景用）。
  Future<Map<String, dynamic>> playlistSongsRaw(String globalCollectionId,
      {int beginIndex = 0, int pageSize = 30}) {
    return _get(KgEndpoints.playlistSongs, {
      'area_code': '1',
      'begin_idx': '$beginIndex',
      'plat': '1',
      'type': '1',
      'mode': '1',
      'personal_switch': '1',
      'extend_fields': 'abtags,hot_cmt,popularization',
      'pagesize': '$pageSize',
      'global_collection_id': globalCollectionId,
    });
  }

  /// 概念版/豪华版 VIP 信息（get_union_vip）。
  ///
  /// 必须带 `product_type=svip`（参照实现还带 `opt_product_types=dvip,qvip`），
  /// 否则 concept 下的 svip 条目根本不下发，只剩 tvip 一条；
  /// `busi_type=all` 在这个接口上不返回任何业务线，只能用 `concept`。
  Future<Map<String, dynamic>> vipDetail() => vipDetailRaw('concept');

  Future<Map<String, dynamic>> vipDetailRaw(String busiType) => _get(
        KgEndpoints.vipDetail,
        {
          'busi_type': busiType,
          'opt_product_types': 'dvip,qvip',
          'product_type': 'svip',
        },
      );

  /// 推荐歌单（specialrec，与 `PlaylistSummary.fromRecommend` 字段对齐）。
  Future<Map<String, dynamic>> specialRecommend(
      {int categoryId = 0, int page = 1, int pageSize = 30}) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    return _post(KgEndpoints.specialRecommend, {
      'appid': '${identity.appid}',
      'mid': identity.mid,
      'clientver': '${identity.clientver}',
      'platform': 'android',
      'clienttime': now,
      'userid': identity.userid,
      'module_id': 1,
      'page': page,
      'pagesize': pageSize,
      'key': loginKey,
      'special_recommend': {
        'withtag': 1,
        'withsong': 0,
        'sort': 1,
        'ugc': 1,
        'is_selected': 0,
        'withrecommend': 1,
        'area_code': 1,
        'categoryid': categoryId,
      },
      'req_multi': 1,
      'retrun_min': 5,
      'return_special_falg': 1,
    });
  }

  /// 新歌速递（`data` 直接是曲目 List，映射 `Song.fromTopSong`）。
  Future<Map<String, dynamic>> newSongs(
      {int rankId = 21608, int page = 1, int pageSize = 30}) {
    return _post(KgEndpoints.newSongPublish, {
      'rank_id': rankId,
      'userid': identity.userid,
      'page': page,
      'pagesize': pageSize,
      'tags': [],
    });
  }

  /// 单卡推荐（首页「猜你喜欢/小众宝藏」等卡片，`data.song_list` 为 kmr 结构）。
  Future<Map<String, dynamic>> singleCardRecommend(int cardId) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    const fakem = '60f7ebf1f812edbac3c63a7310001701760f';
    return _post(
      KgEndpoints.singleCardRecommend,
      {
        'appid': '${identity.appid}',
        'clientver': '${identity.clientver}',
        'platform': 'android',
        'clienttime': now,
        'userid': identity.userid,
        'key': loginKey,
        'fakem': fakem,
        'area_code': 1,
        'mid': identity.mid,
        'uuid': '-',
        'client_playlist': [],
        'u_info': 'a0c35cd40af564444b5584c2754dedec',
      },
      query: {
        'card_id': '$cardId',
        'fakem': fakem,
        'area_code': '1',
        'platform': 'ios',
      },
    );
  }

  /// 新碟上架（`data.chn` 为专辑 List，映射 `TopAlbumItem`）。
  Future<Map<String, dynamic>> mobileNewAlbum(
      {int page = 1, int pageSize = 30}) {
    return _post(KgEndpoints.mobileNewAlbum, {
      'apiver': 20,
      'token': identity.token,
      'page': page,
      'pagesize': pageSize,
      'withpriv': 1,
    });
  }

  /// 专辑商店（无分页参数，单轮约 10 个专辑）。
  Future<Map<String, dynamic>> albumShopClassify() =>
      _get(KgEndpoints.albumShopClassify, const {});

  /// 电台推荐列表（`data` 是 List，映射 `FmStation`）。
  Future<Map<String, dynamic>> fmRcmdList() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    return _post(KgEndpoints.fmRcmdList, {
      'rcmdsongcount': 1,
      'level': 0,
      'area_code': 1,
      'get_tracker': 1,
      'uid': 0,
      'appid': '${identity.appid}',
      'clienttime': now,
      'clientver': '${identity.clientver}',
      'key': loginKey,
      'mid': identity.mid,
    });
  }

  /// 电台分类（`data.class_list` 映射 `FmClassGroup`）。
  Future<Map<String, dynamic>> fmClassSong() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    return _post(KgEndpoints.fmClassSong, {
      'kguid': identity.userid,
      'platform': 'android',
      'uid': identity.userid,
      'get_tracker': 1,
      'appid': '${identity.appid}',
      'clienttime': now,
      'clientver': '${identity.clientver}',
      'key': loginKey,
      'mid': identity.mid,
    });
  }

  /// 电台歌曲（`data` 是分页结构列表）。
  Future<Map<String, dynamic>> fmSongListOffset(
    List<({String fmid, int fmtype, int offset, int size, String singername})> fms,
  ) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    return _post(KgEndpoints.fmSongListOffset, {
      'area_code': 1,
      'data': [
        for (final fm in fms)
          {
            'fmid': fm.fmid,
            'fmtype': fm.fmtype,
            'offset': fm.offset,
            'size': fm.size,
            'singername': fm.singername,
          },
      ],
      'get_tracker': 1,
      'uid': identity.userid,
      'appid': '${identity.appid}',
      'clienttime': now,
      'clientver': '${identity.clientver}',
      'key': loginKey,
      'mid': identity.mid,
    });
  }

  /// 电台图片（`data` 是 List，字段为 fmId/imgUrl100，需转换后映射 FmImage）。
  Future<Map<String, dynamic>> fmInfo(List<String> fmids, {int fmtype = 2}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    return _post(KgEndpoints.fmInfo, {
      'data': [
        for (final fmid in fmids)
          {'fields': 'imgUrl100,imgUrl50', 'fmid': fmid, 'fmtype': fmtype},
      ],
      'dfid': identity.dfid,
      'appid': '${identity.appid}',
      'clienttime': now,
      'clientver': '${identity.clientver}',
      'key': loginKey,
      'mid': identity.mid,
    });
  }

  // ---------------- 决策②补齐 ----------------

  /// 歌手详情（openapi /kmr/v3/author，kg-tid=36）。
  Future<Map<String, dynamic>> authorDetail(String authorId) => _post(
        KgEndpoints.authorDetail,
        {'author_id': authorId},
        extraHeaders: const {'kg-tid': '36'},
      );

  /// 歌手歌曲（openapi /kmr/v1/audio_group/author，kg-tid=220，sort=new→2/hot→1）。
  Future<Map<String, dynamic>> authorAudios(String authorId,
      {int page = 1, int pageSize = 30, bool hot = false}) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    return _post(
      KgEndpoints.authorAudios,
      {
        'appid': '${identity.appid}',
        'clientver': '${identity.clientver}',
        'mid': identity.mid,
        'clienttime': now,
        'key': loginKey,
        'author_id': authorId,
        'pagesize': pageSize,
        'page': page,
        'sort': hot ? 1 : 2,
        'area_code': 'all',
      },
      extraHeaders: const {'kg-tid': '220'},
    );
  }

  /// 领取当天 VIP（youth）。
  Future<Map<String, dynamic>> youthOneDayVip() {
    final today = DateTime.now().toString().substring(0, 10);
    return _post(
      KgEndpoints.youthOneDayVip,
      const {},
      query: {'source_id': '90139', 'receive_day': today},
    );
  }

  /// 听歌升级 VIP 奖励（youth）。
  Future<Map<String, dynamic>> youthUpgradeVip() => _post(
        KgEndpoints.youthUpgradeVip,
        const {},
        query: {'kugouid': identity.userid, 'ad_type': '1'},
      );

  /// 当月已领 VIP 记录（youth）。
  Future<Map<String, dynamic>> youthMonthRecord() => _get(
        KgEndpoints.youthMonthRecord,
        const {'latest_limit': '100'},
      );

  /// 继续播放（playque）。
  Future<Map<String, dynamic>> latestListenSongsRaw({int pageSize = 30}) =>
      _post(KgEndpoints.latestListenSongs, {
        'area_code': '1',
        'sources': ['pc', 'mobile', 'tv', 'car'],
        'userid': int.tryParse(identity.userid) ?? 0,
        'ret_info': 1,
        'token': identity.token,
        'pagesize': pageSize,
      });

  /// 听歌等级上报/查询（userinfo.user，无签名、特殊 clientver，RSA 裸 p）。
  ///
  /// [diffSec] 为空是查询模式；带上则为增量上报。
  Future<Map<String, dynamic>> gradeInfo({int? dSec, int? diffSec}) async {
    const gradeClientVer = 10597;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final uid = int.tryParse(identity.userid) ?? 0;
    final isReport = dSec != null && diffSec != null;
    final body = <String, Object?>{
      'mid': identity.mid,
      'type': 1,
      'uuid': identity.uuid.isEmpty ? '-' : identity.uuid,
      'userid': uid,
      if (isReport) ...{
        'd_sec': dSec,
        'diff_sec': diffSec,
        'y_type': 0,
        'm_type': 0,
      },
    };
    final payload = isReport
        ? {
            'token': identity.token,
            'md5': KgCrypto.md5Hex('$dSec${diffSec}00'),
          }
        : {'clienttime': now, 'userid': uid};
    final p = KgCrypto.rsaRawHex(
      n: BigInt.parse(KgLoginKeys.rsaN, radix: 16),
      e: KgLoginKeys.rsaE,
      data: jsonEncode(payload),
    ).toUpperCase();
    body['p'] = p;
    body['appid'] = '${identity.appid}';
    body['clientver'] = '$gradeClientVer';
    body['clienttime'] = now;
    // 注意：该链路 salt 拼的是固定 clientver，且整个请求不走 Default 签名。
    body['key'] = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}$gradeClientVer$now');

    // 无签名链路：绕过 KgRequestBuilder 的签名注入。
    final uri =
        Uri.parse('${KgEndpoints.gradeInfo.host}${KgEndpoints.gradeInfo.path}')
            .replace(queryParameters: {'dfid': identity.dfid});
    final res = await _client
        .post(
          uri,
          headers: {
            'User-Agent': KgConfig.uaLite,
            'Content-Type': 'application/json; charset=utf-8',
            ...KgConfig.riskHeaders,
          },
          body: jsonEncode(body),
        )
        .timeout(KgConfig.requestTimeout);
    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode} ${KgEndpoints.gradeInfo.path}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) {
      throw StateError('听歌等级响应异常');
    }
    return json;
  }

  /// 用户资料（需登录）。
  Future<Map<String, dynamic>> userInfo() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final pk = KgCrypto.rsaRawHex(
      n: BigInt.parse(KgLoginKeys.rsaN, radix: 16),
      e: KgLoginKeys.rsaE,
      data: jsonEncode({'token': identity.token, 'clienttime': now}),
    ).toUpperCase();
    return _postWithRouter(
      KgEndpoints.userInfo,
      'usercenter.kugou.com',
      {
        'visit_time': now,
        'usertype': 1,
        'p': pk,
        'userid': int.tryParse(identity.userid) ?? 0,
      },
      query: {'plat': '1', 'clienttime': '$now'},
    );
  }

  /// 每日推荐（需登录，返回当日个性化曲目）。
  Future<Map<String, dynamic>> dailyRecommend() => _postWithRouter(
        KgEndpoints.dailyRecommend,
        'everydayrec.service.kugou.com',
        {'platform': 'android', 'userid': identity.userid},
      );

  /// 私人 FM / 电台推荐（需登录）。带 [hash]/[songId]/[playtime] 即为播放反馈。
  Future<Map<String, dynamic>> personalRecommend({
    String? hash,
    String? songId,
    int? playtime,
    bool isOverplay = false,
    int songPoolId = 0,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final key = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    final hasFeedback = hash != null || songId != null || playtime != null;
    return _post(KgEndpoints.personalRecommend, {
      'appid': '${identity.appid}',
      'clienttime': now,
      'mid': identity.mid.isEmpty ? '-' : identity.mid,
      'action': hasFeedback ? 'play' : 'login',
      'recommend_source_locked': 0,
      'song_pool_id': songPoolId,
      'callerid': 0,
      'm_type': 1,
      'platform': 'android',
      'area_code': 1,
      'remain_songcnt': 0,
      'clientver': '${identity.clientver}',
      'is_overplay': isOverplay ? 1 : 0,
      'mode': 'normal',
      'fakem': 'ca981cfc583a4c37f28d2d49000013c16a0a',
      'key': key,
      if (identity.userid != '0') ...{
        'userid': identity.userid,
        'kguid': identity.userid,
      },
      if (identity.token.isNotEmpty) 'token': identity.token,
      if (hash != null && hash.isNotEmpty) 'hash': hash,
      if (songId != null && songId.isNotEmpty) 'songid': songId,
      'playtime': ?playtime,
    });
  }

  /// 云盘歌曲列表（需登录）。请求体与响应都是歌单 AES 包装的二进制。
  Future<Map<String, dynamic>> cloudListRaw({int page = 1, int pageSize = 30}) async {
    final (cipherB64, aesKey) = KgCrypto.playlistAesEncrypt(
        jsonEncode({'page': page, 'pagesize': pageSize, 'getkmr': 1}));
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    final p = KgCrypto.rsaPkcs1Hex(
      n: BigInt.parse(KgLoginKeys.rsaN, radix: 16),
      e: KgLoginKeys.rsaE,
      data: jsonEncode({
        'aes': aesKey,
        'uid': identity.userid,
        'token': identity.token,
      }),
    ).toUpperCase();
    final uri = Uri.parse(
            '${KgEndpoints.cloudList.host}${KgEndpoints.cloudList.path}')
        .replace(queryParameters: {
      'clienttime': '$now',
      'mid': identity.mid,
      'key': loginKey,
      'clientver': '${identity.clientver}',
      'appid': '${identity.appid}',
      'p': p,
    });
    final res = await _client.post(
      uri,
      headers: {
        'User-Agent': KgConfig.uaLite,
        'Content-Type': 'application/octet-stream',
        ...KgConfig.riskHeaders,
      },
      body: base64Decode(cipherB64),
    ).timeout(KgConfig.requestTimeout);
    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode} ${KgEndpoints.cloudList.path}');
    }
    String plain;
    try {
      plain = KgCrypto.playlistAesDecrypt(res.bodyBytes, aesKey);
    } catch (_) {
      // 部分网关会先返回 {"data":"<Base64 密文>"} 外壳。
      final text = utf8.decode(res.bodyBytes);
      final json = jsonDecode(text);
      final encrypted = json is Map ? json['data'] : null;
      if (encrypted is! String || encrypted.isEmpty) rethrow;
      plain = KgCrypto.playlistAesDecrypt(base64Decode(encrypted), aesKey);
    }
    final json = jsonDecode(plain);
    if (json is! Map<String, dynamic>) throw StateError('云盘响应异常');
    return json;
  }

  /// 云盘歌曲直链（需登录）。
  Future<Map<String, dynamic>> cloudSongUrl(
    String hash, {
    String albumAudioId = '0',
    String audioId = '0',
    String name = '',
    int pid = 20026,
  }) {
    final normalized = hash.toLowerCase();
    final key = KgCrypto.md5Hex('musicclound$normalized$pid${KgConfig.saltCloud}');
    return _get(KgEndpoints.cloudSongUrl, {
      'hash': normalized,
      'ssa_flag': 'is_fromtrack',
      'version': '20102',
      'ssl': '0',
      'album_audio_id': albumAudioId,
      'pid': '$pid',
      'audio_id': audioId,
      'kv_id': '2',
      'key': key,
      'bucket': 'musicclound',
      'name': name,
      'with_res_tag': '0',
    });
  }

  /// 向歌单追加歌曲（需登录）。
  Future<Map<String, dynamic>> addSongsToPlaylist(
      String listId, List<Song> songs) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return _post(
      KgEndpoints.addSongs,
      {
        'userid': identity.userid,
        'token': identity.token,
        'listid': listId,
        'list_ver': 0,
        'type': 0,
        'slow_upload': 1,
        'scene': 'false;null',
        'data': [
          for (final song in songs)
            {
              'number': 1,
              'name': song.title,
              'hash': song.hash,
              'size': 0,
              'sort': 0,
              'timelen': 0,
              'bitrate': 0,
              'album_id': int.tryParse(song.albumId ?? '') ?? 0,
              'mixsongid': int.tryParse(song.albumAudioId ?? '') ?? 0,
            },
        ],
      },
      query: {
        'last_time': '$now',
        'last_area': 'gztx',
        'userid': identity.userid,
        'token': identity.token,
      },
    );
  }

  /// 从歌单删除歌曲（需登录）。[fileIds] 是歌单内 fileid，不是 hash。
  Future<Map<String, dynamic>> removeSongsFromPlaylist(
      String listId, List<int> fileIds) {
    return _post(KgEndpoints.deleteSongs, {
      'listid': listId,
      'userid': identity.userid,
      'data': [
        for (final id in fileIds) {'fileid': id},
      ],
      'type': 0,
      'token': identity.token,
      'list_ver': 0,
    });
  }

  /// 新建歌单（需登录）。
  Future<Map<String, dynamic>> createPlaylist(String name,
      {bool private = false}) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return _post(
      KgEndpoints.addList,
      {
        'userid': identity.userid,
        'token': identity.token,
        'total_ver': 0,
        'name': name,
        'type': 0,
        'source': 1,
        'is_pri': private ? 1 : 0,
        'list_create_userid': identity.userid,
        'list_create_listid': 0,
        'list_create_gid': '',
        'from_shupinmv': 0,
      },
      query: {
        'last_time': '$now',
        'last_area': 'gztx',
        'userid': identity.userid,
        'token': identity.token,
      },
    );
  }

  /// 删除/取消收藏歌单（需登录）。
  ///
  /// 请求体是歌单 AES 包装的 Base64（text/plain），gateway 链路必须带
  /// Default 签名，否则返回 20006 参数错误（实测）。
  Future<Map<String, dynamic>> deletePlaylist(String listId) async {
    final (cipherB64, aesKey) = KgCrypto.playlistAesEncrypt(jsonEncode(
        {'listid': int.tryParse(listId) ?? listId, 'total_ver': 0, 'type': 1}));
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final loginKey = KgCrypto.md5Hex(
        '${identity.appid}${KgConfig.saltLite}${identity.clientver}$now');
    final p = KgCrypto.rsaPkcs1Hex(
      n: BigInt.parse(KgLoginKeys.rsaN, radix: 16),
      e: KgLoginKeys.rsaE,
      data: jsonEncode(
          {'aes': aesKey, 'uid': identity.userid, 'token': identity.token}),
    ).toUpperCase();
    final req = KgRequestBuilder.build(
      baseUrl: KgConfig.hostGateway,
      path: KgEndpoints.deleteList.path,
      identity: identity,
      router: KgEndpoints.deleteList.router,
      params: {
        'clienttime': '$now',
        'last_area': 'gztx',
        'last_time': '$now',
        'key': loginKey,
        'p': p,
      },
      body: cipherB64,
      extraHeaders: const {'Content-Type': 'text/plain'},
    );
    final res = await _client
        .post(req.uri, headers: req.headers, body: req.body)
        .timeout(KgConfig.requestTimeout);
    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode} ${KgEndpoints.deleteList.path}');
    }
    String plain;
    try {
      plain = KgCrypto.playlistAesDecrypt(res.bodyBytes, aesKey);
    } catch (_) {
      // 部分网关会返回 {"data":"<Base64 密文>"} 外壳。
      final json = jsonDecode(utf8.decode(res.bodyBytes));
      final encrypted = json is Map ? json['data'] : null;
      if (encrypted is! String || encrypted.isEmpty) rethrow;
      plain = KgCrypto.playlistAesDecrypt(base64Decode(encrypted), aesKey);
    }
    final json = jsonDecode(plain);
    if (json is! Map<String, dynamic>) throw StateError('删除歌单响应异常');
    return json;
  }

  /// 用户歌单曲目（/v4/get_list_all_file，需登录）。
  Future<List<Song>> listAllFile(String listId, {int page = 1, int pageSize = 50}) async =>
      parseListFileSongs(await listAllFileRawList(listId, page: page, pageSize: pageSize));

  Future<List<dynamic>> listAllFileRawList(String listId, {int page = 1, int pageSize = 50}) async {
    final json = await listAllFileRaw(listId, page: page, pageSize: pageSize);
    final data = json['data'];
    final list = data is Map ? data['songs'] ?? data['info'] ?? data['list'] : data;
    return list is List ? list : const [];
  }

  Future<Map<String, dynamic>> listAllFileRaw(
    String listId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    final json = await _postWithRouter(
      KgEndpoints.listAllFile,
      'cloudlist.service.kugou.com',
      {
        'listid': listId,
        'userid': identity.userid,
        'area_code': 1,
        'show_relate_goods': 0,
        'pagesize': pageSize,
        'allplatform': 1,
        'show_cover': 1,
        'type': 0,
        'token': identity.token,
        'page': page,
      },
    );
    return json;
  }

  /// 用户歌单（自建+收藏，需登录）。
  Future<List<Map<String, dynamic>>> userPlaylists({int page = 1, int pageSize = 30}) async {
    final json = await _postWithRouter(
      KgEndpoints.userPlaylists,
      'cloudlist.service.kugou.com',
      {
        'userid': identity.userid,
        'token': identity.token,
        'total_ver': 979,
        'type': 2,
        'page': page,
        'pagesize': pageSize,
      },
      query: {'plat': '1', 'userid': identity.userid, 'token': identity.token},
    );
    final data = json['data'];
    final list = data is Map ? data['info'] ?? data['list'] : data;
    if (list is! List) return const [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> _postWithRouter(
    KgEndpoint ep,
    String router,
    Map<String, Object?> body, {
    Map<String, String> query = const {},
  }) =>
      _post(ep, body, router: router, query: query);

  /// 领取当天「概念版听歌权益」（每日一次，幂等）。
  Future<Map<String, dynamic>> claimDailyVip({DateTime? day}) {
    final d = day ?? DateTime.now();
    final receiveDay =
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return _post(KgEndpoints.claimDailyVip, const {},
        query: {'source_id': '90139', 'receive_day': receiveDay});
  }

  /// 取播放地址（v6，Default 签名；V5 签名接口不通时的备选）。
  Future<Map<String, dynamic>> playUrlV6(
    String hash, {
    String albumAudioId = '',
    String token = '',
    String vipToken = '',
    int vipType = 0,
    String userId = '0',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final trackerKey = KgSigner.signV5(
      hash: hash,
      salt: KgConfig.saltV5,
      appid: identity.appid,
      mid: identity.mid,
      userid: userId,
    );
    return _post(KgEndpoints.playUrlV6, {
      'area_code': '1',
      'behavior': 'play',
      // 概念版匿名只认这三档；带 hires/super 会被判 invalid quality。
      'qualities': const ['128', '320', 'flac'],
      'resource': {
        'album_audio_id': albumAudioId,
        'collect_list_id': '3',
        'collect_time': now,
        'hash': hash,
        'id': 0,
        'page_id': 1,
        'type': 'audio',
      },
      'token': token,
      'tracker_param': {
        'all_m': 1,
        'auth': '',
        'is_free_part': 0,
        'key': trackerKey,
        'module_id': 0,
        'need_climax': 1,
        'need_xcdn': 1,
        'open_time': '',
        'pid': '411',
        'pidversion': '3001',
        'priv_vip_type': '6',
        'viptoken': vipToken,
      },
      'userid': userId,
      'vip': vipType,
    });
  }

  /// 解析可直接播放的直链：优先取 v6 的 url，其次取 info.tracker_url 里码率最高的一条。
  Future<({String url, int bitrate})?> streamUrl(
    String hash, {
    String albumAudioId = '',
    String token = '',
    String vipToken = '',
    int vipType = 0,
    String userId = '0',
  }) async {
    final json = await playUrlV6(
      hash,
      albumAudioId: albumAudioId,
      token: token,
      vipToken: vipToken,
      vipType: vipType,
      userId: userId,
    );
    return parseStreamUrl(json);
  }

  /// 按用户选择的音质挑直链：精确档优先，其次就近降档，最后才向上兜底。
  ///
  /// v6 一次返回 128/320/flac 三条候选，但**只有账号有权益的那档才带直链**
  /// （无权益的条目仍是完整元数据、url 为空）。因此档位不能靠请求参数约束，
  /// 只能拿到候选后按 [quality] 挑。
  static ({String url, int bitrate})? parseStreamUrlForQuality(
    Map<String, dynamic> json,
    AudioQuality quality,
  ) {
    final data = json['data'];
    if (data is! List) return null;
    final wanted = quality.index;
    final pool = <({int rank, String url, int bitrate})>[];
    for (final item in data.whereType<Map>()) {
      final url = _streamUrlOf(item);
      if (url.isEmpty) continue;
      final info = item['info'];
      final bitrate = info is Map
          ? (info['bitrate'] as num?)?.toInt() ?? 0
          : (item['bitrate'] as num?)?.toInt() ?? 0;
      pool.add((rank: _streamRankOf(item), url: url, bitrate: bitrate));
    }
    if (pool.isEmpty) return null;
    pool.sort((a, b) {
      final da = a.rank - wanted;
      final db = b.rank - wanted;
      // 0=精确档, 1=低于目标(降档), 2=高于目标(升档)
      int bucket(int d) => d == 0 ? 0 : (d < 0 ? 1 : 2);
      final ba = bucket(da);
      final bb = bucket(db);
      if (ba != bb) return ba.compareTo(bb);
      if (da != db) return da.abs().compareTo(db.abs());
      return b.bitrate.compareTo(a.bitrate);
    });
    final best = pool.first;
    return (url: best.url, bitrate: best.bitrate);
  }

  /// 单条候选的直链：`url` 可能是字符串或数组，取不到时回落到 `info.tracker_url`。
  static String _streamUrlOf(Map item) {
    final direct = item['url'];
    if (direct is String && direct.isNotEmpty) return direct;
    if (direct is List && direct.isNotEmpty) {
      final first = '${direct.first}';
      if (first.isNotEmpty) return first;
    }
    final info = item['info'];
    final trackers = info is Map ? info['tracker_url'] : null;
    if (trackers is String && trackers.isNotEmpty) return trackers;
    if (trackers is List && trackers.isNotEmpty) return '${trackers.first}';
    return '';
  }

  /// 候选档位：standard=0 / high=1 / lossless=2，优先读 `quality` 字段。
  static int _streamRankOf(Map item) {
    final q = '${item['quality'] ?? ''}'.toLowerCase();
    if (q == 'flac') return 2;
    if (q == '320') return 1;
    if (q == '128') return 0;
    final info = item['info'];
    if (info is Map) {
      if ('${info['extname'] ?? ''}'.toLowerCase() == 'flac') return 2;
      final br = (info['bitrate'] as num?)?.toInt() ?? 0;
      if (br >= 900) return 2;
      if (br >= 300) return 1;
      return 0;
    }
    final topBr = (item['bitrate'] as num?)?.toInt() ?? 0;
    if (topBr >= 900) return 2;
    if (topBr >= 300) return 1;
    return 0;
  }

  /// 从 v6 响应中挑出最佳直链（纯函数，便于单测）。
  static ({String url, int bitrate})? parseStreamUrl(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! List || data.isEmpty) return null;
    String bestUrl = '';
    var bestBitrate = 0;
    for (final item in data.whereType<Map>()) {
      final info = item['info'];
      final bitrate = info is Map ? (info['bitrate'] as num?)?.toInt() ?? 0 : 0;
      final direct = '${item['url'] ?? ''}';
      final trackers = info is Map ? info['tracker_url'] : null;
      final candidate = direct.isNotEmpty
          ? direct
          : (trackers is List && trackers.isNotEmpty ? '${trackers.first}' : '');
      if (candidate.isEmpty) continue;
      if (candidate.isNotEmpty && bitrate >= bestBitrate) {
        bestUrl = candidate;
        bestBitrate = bitrate;
      }
    }
    if (bestUrl.isEmpty) return null;
    return (url: bestUrl, bitrate: bestBitrate);
  }

  /// 音质权限（匿名可用）。
  Future<Map<String, dynamic>> privilegeLite(String hash, {String albumId = '0'}) =>
      _post(KgEndpoints.privilegeLite, {
        'appid': '${KgConfig.appidLite}',
        'area_code': 1,
        'behavior': 'play',
        'clientver': '${KgConfig.clientverLite}',
        'need_hash_offset': 1,
        'relate': 1,
        'support_verify': 1,
        'resource': [
          {'type': 0, 'page_id': 0, 'hash': hash, 'album_id': albumId},
        ],
        'qualities': const [
          '128', '320', 'flac', 'hires', 'viper_atmos', 'viper_tape',
          'viper_clear', 'super', 'multitrack',
        ],
      });

  /// 取播放地址（V5 签名）。匿名通常返回 20028「需要验证」，登录后可用。
  Future<Map<String, dynamic>> playUrlV5(
    String hash, {
    String quality = '320',
    String albumId = '0',
    String albumAudioId = '0',
  }) async {
    final key = KgSigner.signV5(
      hash: hash.toLowerCase(),
      salt: KgConfig.saltV5,
      appid: identity.appid,
      mid: identity.mid,
      userid: identity.userid,
    );
    final req = KgRequestBuilder.build(
      baseUrl: KgEndpoints.playUrlV5.host,
      path: KgEndpoints.playUrlV5.path,
      identity: identity,
      router: KgEndpoints.playUrlV5.router,
      params: {
        'album_id': albumId,
        'area_code': '1',
        'hash': hash.toLowerCase(),
        'ssa_flag': 'is_fromtrack',
        'version': '11430',
        'page_id': '967177915',
        'quality': quality,
        'album_audio_id': albumAudioId,
        'behavior': 'play',
        'pid': '411',
        'cmd': '26',
        'pidversion': '3001',
        'IsFreePart': '0',
        'ppage_id': '356753938,823673182,967485191',
        'cdnBackup': '1',
        'module': '',
        'clientver': '11430',
        'key': key,
      },
    );
    final res = await _client
        .get(req.uri, headers: req.headers)
        .timeout(KgConfig.requestTimeout);
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) throw StateError('v5/url 响应异常');
    return json;
  }

  /// 专辑曲目。
  Future<List<Song>> albumSongs(String albumId,
      {int page = 1, int pageSize = 30}) async {
    final json = await _post(
      KgEndpoints.albumSongs,
      {'album_id': albumId, 'is_buy': 0, 'page': page, 'pagesize': pageSize},
      extraHeaders: const {'kg-tid': '255'},
    );
    final data = json['data'];
    final list = data is Map ? data['songlist'] ?? data['songs'] ?? data['info'] : data;
    if (list is! List) return const [];
    return parseKmrSongs(list);
  }

  /// 歌手详情。
  Future<Map<String, dynamic>> artistDetail(String authorId) => _post(
        KgEndpoints.artistDetail,
        {'author_id': authorId},
        extraHeaders: const {'kg-tid': '36'},
      );

  Future<Map<String, dynamic>> _post(
    KgEndpoint ep,
    Map<String, Object?> body, {
    Map<String, String> extraHeaders = const {},
    Map<String, String> query = const {},
    String? router,
  }) async {
    final req = KgRequestBuilder.build(
      baseUrl: ep.host,
      path: ep.path,
      identity: identity,
      router: router ?? ep.router,
      params: query,
      body: jsonEncode(body),
    );
    final res = await _client
        .post(req.uri, headers: {...req.headers, ...extraHeaders}, body: req.body)
        .timeout(KgConfig.requestTimeout);
    if (res.statusCode != 200) throw StateError('HTTP ${res.statusCode} ${ep.path}');
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) throw StateError('响应异常 ${ep.path}');
    return json;
  }

  static String? _fixImg(String url) =>
      url.isEmpty ? null : url.replaceAll('{size}', '400');

  /// 歌单文件列表（`/v4/get_list_all_file`、`/pubsongs`）的歌曲映射。
  ///
  /// 与 kmr 结构不同，这里的条目是扁平字段：`fileid` 是歌单内文件序号
  /// （删除曲目必须用它，不能用 hash），`name` 常带 `.mp3` 后缀。
  static List<Song> parseListFileSongs(List<dynamic> list) {
    final songs = <Song>[];
    for (final item in list.whereType<Map>()) {
      final json = Map<String, dynamic>.from(item);
      final rawName = asString(json['name'] ?? json['filename']) ?? '';
      json['name'] = _cleanTitle(rawName);
      final song = Song.fromPlaylist(json);
      if (song.hash.isEmpty) continue;
      songs.add(song);
    }
    return songs;
  }

  /// kmr 结构化歌曲（audio_info/album_info 嵌套），榜单与专辑接口使用。
  static List<Song> parseKmrSongs(List<dynamic> list) {
    final songs = <Song>[];
    for (final item in list.whereType<Map>()) {
      final audio = item['audio_info'];
      final album = item['album_info'];
      // kmr 的 audio_info 按音质分字段存 hash（hash_flac/hash_320/hash_128）。
      final hash = audio is Map
          ? _firstNonEmpty([audio['hash_flac'], audio['hash_320'], audio['hash_128'], audio['hash_high'], audio['hash']])
          : '${item['hash'] ?? item['FileHash'] ?? ''}';
      if (hash.isEmpty) continue;
      final base = item['base'];
      final authors = item['authors'];
      final title = _cleanTitle(
          '${item['songname'] ?? item['name'] ?? item['filename'] ?? (base is Map ? base['audio_name'] : null) ?? item['FileName'] ?? ''}');
      if (title.isEmpty) continue;
      songs.add(Song(
        id: hash,
        title: title,
        artist: _artistOf(item, base, authors),
        hash: hash,
        albumId: (item['album_id'] ?? (base is Map ? base['album_id'] : null))?.toString(),
        albumAudioId:
            (item['album_audio_id'] ?? (base is Map ? base['album_audio_id'] : null))?.toString(),
        albumName: album is Map ? '${album['album_name'] ?? ''}' : null,
        coverUrl: _fixImg(album is Map ? '${album['cover'] ?? album['sizable_cover'] ?? ''}' : ''),
        duration: _durationOf(audio) ??
            ((item['timelen'] as num?) == null
                ? null
                : Duration(seconds: (item['timelen'] as num).toInt())),
      ));
    }
    return songs;
  }

  /// 去扩展名与「歌手 - 」前缀。
  static String _cleanTitle(String raw) {
    var t = raw;
    for (final ext in ['.mp3', '.flac', '.m4a', '.ape', '.wav']) {
      if (t.toLowerCase().endsWith(ext)) {
        t = t.substring(0, t.length - ext.length);
        break;
      }
    }
    final sep = t.lastIndexOf(' - ');
    if (sep > 0) t = t.substring(sep + 3);
    return t.trim();
  }

  static String? _singerNames(Object? singers) {
    if (singers is! List) return null;
    final names = singers
        .whereType<Map>()
        .map((e) => '${e['name'] ?? ''}')
        .where((n) => n.isNotEmpty)
        .toList();
    return names.isEmpty ? null : names.join('/');
  }

  static String _artistOf(Object? item, Object? base, Object? authors) {
    final direct = item is Map
        ? '${item['author_name'] ?? item['SingerName'] ?? _singerNames(item['singerinfo']) ?? ''}'
        : '';
    if (direct.isNotEmpty) return direct;
    if (base is Map) {
      final fromBase = '${base['author_name'] ?? ''}';
      if (fromBase.isNotEmpty) return fromBase;
    }
    if (authors is List && authors.isNotEmpty) {
      final first = authors.first;
      if (first is Map) return '${first['author_name'] ?? ''}';
    }
    return '';
  }

  static String _firstNonEmpty(List<Object?> values) {
    for (final v in values) {
      final s = '${v ?? ''}';
      if (s.isNotEmpty && s != 'null') return s;
    }
    return '';
  }

  static Duration? _durationOf(Object? audio) {
    if (audio is! Map) return null;
    final seconds = _firstNonEmpty([audio['duration_flac'], audio['duration_320'], audio['duration_128'], audio['duration']]);
    final value = int.tryParse(seconds);
    return value == null ? null : Duration(seconds: value);
  }

  /// 通用歌曲数组映射（榜单/歌单/专辑共用 FileHash+FileName 结构）。
  static List<Song> parseSongList(List<dynamic> list) {
    final songs = <Song>[];
    for (final item in list.whereType<Map>()) {
      final hash = '${item['FileHash'] ?? item['hash'] ?? ''}';
      if (hash.isEmpty) continue;
      final fileName = '${item['FileName'] ?? item['filename'] ?? ''}';
      final title = '${item['OriSongName'] ?? item['songname'] ?? ''}'.isNotEmpty
          ? '${item['OriSongName'] ?? item['songname']}'
          : (fileName.contains(' - ') ? fileName.split(' - ').last : fileName);
      songs.add(Song(
        id: hash,
        title: title,
        artist: '${item['SingerName'] ?? item['singername'] ?? ''}',
        hash: hash,
        albumId: (item['AlbumID'] ?? item['album_id'])?.toString(),
        albumAudioId: (item['AlbumAudioID'] ?? item['album_audio_id'])?.toString(),
        duration: (item['Duration'] ?? item['duration']) is num
            ? Duration(seconds: ((item['Duration'] ?? item['duration']) as num).toInt())
            : null,
      ));
    }
    return songs;
  }

  Future<Map<String, dynamic>> _get(
      KgEndpoint ep, Map<String, String> params,
      {String salt = KgConfig.saltLite}) async {
    final req = KgRequestBuilder.build(
      baseUrl: ep.host,
      path: ep.path,
      identity: identity,
      params: params,
      router: ep.router,
      salt: salt,
    );
    final res = await _client
        .get(req.uri, headers: req.headers)
        .timeout(KgConfig.requestTimeout);
    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode} ${ep.path}');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is! Map<String, dynamic>) {
      throw StateError('响应不是对象: ${ep.path}');
    }
    return body;
  }

  /// 映射搜索结果。优先 OriSongName 作标题；缺失字段的条目直接跳过。
  static List<Song> parseSearchSongs(Map<String, dynamic> json) {
    final data = json['data'];
    final lists = data is Map ? data['lists'] : null;
    if (lists is! List) return const [];
    final songs = <Song>[];
    for (final item in lists.whereType<Map>()) {
      final hash = '${item['FileHash'] ?? ''}';
      if (hash.isEmpty) continue;
      final fileName = '${item['FileName'] ?? ''}';
      final title = '${item['OriSongName'] ?? ''}'.isNotEmpty
          ? '${item['OriSongName']}'
          : (fileName.contains(' - ') ? fileName.split(' - ').last : fileName);
      songs.add(Song(
        id: hash,
        title: title,
        artist: '${item['SingerName'] ?? ''}',
        hash: hash,
        albumId: item['AlbumID']?.toString(),
        albumAudioId: (item['Audioid'] ?? item['AlbumAudioID'])?.toString(),
        albumName: '${item['AlbumName'] ?? ''}'.isEmpty ? null : '${item['AlbumName']}',
        coverUrl: _fixImg('${item['AlbumImage'] ?? item['Image'] ?? ''}'),
        duration: (item['Duration'] as num?) == null
            ? null
            : Duration(seconds: (item['Duration'] as num).toInt()),
        // Singers[] 供歌手页跳转（openapi /kmr/v3/author，id 如 张学友=3521）。
        artists: [
          for (final s in (item['Singers'] as List? ?? const [])
              .whereType<Map>())
            ArtistRef(
              id: '${s['id'] ?? ''}',
              name: '${s['name'] ?? ''}',
            ),
        ],
      ));
    }
    return songs;
  }
}
