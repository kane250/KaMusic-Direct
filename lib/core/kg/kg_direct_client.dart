import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/music_models.dart';
import 'kg_crypto.dart';
import 'kg_config.dart';
import 'kg_device.dart';
import 'kg_login.dart';
import 'kg_read_api.dart';
import 'kg_session.dart';
import 'kg_transport.dart';

/// 直连通道门面：把已验证的直连能力翻译成现有模型。
class KgDirectClient {
  KgDirectClient._();

  static final KgDirectClient instance = KgDirectClient._();

  static const _enabledKey = 'settings.kg_direct_enabled';

  final KgDeviceStore _deviceStore = KgDeviceStore();
  final KgSessionStore _sessionStore = KgSessionStore();
  final http.Client _http = http.Client();

  KgDevice? _device;
  KgSession _session = const KgSession();

  Future<bool> isEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // 酷狗已改为「仅直连」：默认开启，关闭仅作为应急回退。
      return prefs.getBool(_enabledKey) ?? true;
    } catch (_) {
      // 测试环境或插件不可用时按关闭处理，避免影响主链路。
      return false;
    }
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
  }

  Future<void> _warmUp() async {
    _device ??= await _deviceStore.load();
    _session = await _sessionStore.load();
  }

  bool get isLoggedIn => _session.isLoggedIn;

  Future<KgReadApi> _api() async {
    await _warmUp();
    final d = _device!;
    return KgReadApi(
      identity: KgIdentity(
        dfid: d.dfid,
        mid: d.mid,
        uuid: d.uuid,
        userid: _session.userid,
        token: _session.token,
      ),
    );
  }

  /// 发送短信验证码（直连）。
  Future<void> sendCode(String mobile) async {
    await _warmUp();
    final d = _device!;
    final req = KgLoginBuilder.sendCode(
      mobile,
      KgIdentity(dfid: d.dfid, mid: d.mid, uuid: d.uuid),
    );
    final res = await _http.post(req.uri, headers: req.headers, body: req.body);
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is Map && json['status'] != 1) {
      throw StateError('${json['error'] ?? json['errmsg'] ?? '发送失败'}');
    }
  }

  /// 清空直连会话（退出登录）。
  Future<void> clearSession() async {
    await _sessionStore.clear();
    _session = const KgSession();
  }

  /// 扫码登录：获取二维码（Web 盐直连）。
  Future<QrCodeInfo> qrKey() async {
    await _warmUp();
    final d = _device!;
    final req = KgLoginBuilder.qrKey(
      identity: KgIdentity(
        dfid: d.dfid,
        mid: d.mid,
        uuid: d.uuid,
        appid: KgConfig.appidWeb,
        clientver: KgConfig.clientverWeb,
      ),
    );
    final res = await _http.get(req.uri, headers: req.headers);
    if (res.statusCode != 200) throw StateError('HTTP ${res.statusCode} qrcode');
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map) throw StateError('二维码响应异常');
    final map = Map<String, dynamic>.from(json);
    if (map['status'] == 0 || (map['qrcode'] == null || '${map['qrcode']}'.isEmpty)) {
      throw StateError('${map['error'] ?? '获取二维码失败'}');
    }
    return QrCodeInfo.fromJson(map);
  }

  /// 扫码登录：轮询状态（Web 盐直连）。
  Future<QrCheckResult> qrCheck(String key) async {
    await _warmUp();
    final d = _device!;
    final req = KgLoginBuilder.qrCheck(
      key,
      identity: KgIdentity(
        dfid: d.dfid,
        mid: d.mid,
        uuid: d.uuid,
        appid: KgConfig.appidWeb,
        clientver: KgConfig.clientverWeb,
      ),
    );
    final res = await _http.get(req.uri, headers: req.headers);
    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode} get_userinfo_qrcode');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map) throw StateError('扫码状态响应异常');
    return QrCheckResult.fromJson(Map<String, dynamic>.from(json));
  }

  /// 读取当前直连会话（启动恢复用）。
  Future<KgSession> currentSession() async {
    await _warmUp();
    return _session;
  }

  Future<KgSession> loginByCode(String mobile, String code) async {
    await _warmUp();
    final d = _device!;
    final install = KgInstallInfo(guid: d.guid, mac: _hex(32), dev: _dev());
    final (req, aesKey) = KgLoginBuilder.loginByCode(
      mobile: mobile,
      code: code,
      install: install,
      identity: KgIdentity(dfid: d.dfid, mid: d.mid, uuid: d.uuid),
    );
    final res = await _http.post(req.uri, headers: req.headers, body: req.body);
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) throw StateError('登录响应异常');
    var data = (json['data'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    if (json['status'] == 1 && data['secu_params'] is String) {
      final plain = KgCrypto.aes256CbcDecryptHex(aesKey, data['secu_params'] as String);
      final dec = jsonDecode(plain);
      if (dec is Map) data = {...data, ...dec.cast<String, dynamic>()};
    }
    if (json['status'] != 1) {
      throw StateError('${json['error'] ?? json['errmsg'] ?? '登录失败(${json['error_code']})'}');
    }
    final session = KgSession(
      userid: '${data['userid'] ?? '0'}',
      token: '${data['token'] ?? ''}',
      t1: '${data['t1'] ?? ''}',
      vipType: (data['vip_type'] as num?)?.toInt() ?? 0,
      vipToken: '${data['vip_token'] ?? ''}',
      nickname: '${data['nickname'] ?? ''}',
    );
    await _sessionStore.save(session);
    _session = session;
    return session;
  }

  Future<List<PlaylistSummary>> userPlaylists({int page = 1, int pageSize = 30}) async {
    final api = await _api();
    final raw = await api.userPlaylists(page: page, pageSize: pageSize);
    return [
      for (final item in raw)
        PlaylistSummary.fromKugouList(
          Map<String, dynamic>.from(item),
          currentUserId: _session.userid,
        ),
    ];
  }

  Future<List<Song>> playlistSongs(String listId, {int page = 1, int pageSize = 50}) async {
    final api = await _api();
    if (listId.startsWith('collection_')) {
      // 收藏/市场歌单按 global_collection_id 拉取，begin_idx 是起始条数。
      return api.playlistSongs(
        listId,
        beginIndex: (page - 1) * pageSize,
        pageSize: pageSize,
      );
    }
    return api.listAllFile(listId, page: page, pageSize: pageSize);
  }

  /// 一次性取完收藏歌单：`/pubsongs` 按 pagesize 返回原始条数，
  /// 用一个大 pagesize 直接拿全量，避免分页边界丢歌。
  Future<List<Song>> playlistSongsAll(String listId) async {
    final api = await _api();
    if (listId.startsWith('collection_')) {
      return api.playlistSongs(listId, beginIndex: 0, pageSize: 1000);
    }
    final all = <Song>[];
    var page = 1;
    while (true) {
      final batch = await api.listAllFile(listId, page: page, pageSize: 200);
      if (batch.isEmpty) break;
      all.addAll(batch);
      if (batch.length < 200) break;
      page++;
    }
    return all;
  }

  /// 歌单写操作：追加歌曲（需登录）。
  Future<void> addSongsToPlaylist(String listId, List<Song> songs) async {
    if (songs.isEmpty) return;
    final api = await _api();
    final json = await api.addSongsToPlaylist(listId, songs);
    _ensureOk(json, '添加歌曲');
  }

  /// 歌单写操作：删除歌曲（需登录）。fileId 必须是歌单内 fileid。
  Future<void> removeSongsFromPlaylist(String listId, List<int> fileIds) async {
    if (fileIds.isEmpty) return;
    final api = await _api();
    final json = await api.removeSongsFromPlaylist(listId, fileIds);
    _ensureOk(json, '删除歌曲');
  }

  /// 新建歌单（需登录）。
  Future<void> createPlaylist(String name, {bool private = false}) async {
    final api = await _api();
    final json = await api.createPlaylist(name, private: private);
    _ensureOk(json, '新建歌单');
  }

  /// 删除/取消收藏歌单（需登录）。
  Future<void> deletePlaylist(String listId) async {
    final api = await _api();
    final json = await api.deletePlaylist(listId);
    _ensureOk(json, '删除歌单');
  }

  void _ensureOk(Map<String, dynamic> json, String action) {
    final status = (json['status'] as num?)?.toInt();
    final code = (json['error_code'] as num?)?.toInt();
    if (status == 1 && (code == null || code == 0)) return;
    throw StateError('$action失败（status=$status error_code=$code ${json['error'] ?? json['errmsg'] ?? ''}）');
  }

  /// 歌单信息：优先在「我的歌单」里按 id / global id 反查。
  Future<PlaylistSummary> playlistInfo(String id) async {
    final lists = await userPlaylists(pageSize: 100);
    for (final item in lists) {
      if (item.id == id ||
          item.sourceGlobalId == id ||
          item.sourceListId == id) {
        return item;
      }
    }
    throw StateError('直连未找到歌单 $id');
  }

  Future<List<Song>> searchSongs(String keyword, {int page = 1, int pageSize = 30}) async {
    final api = await _api();
    return api.searchSongs(keyword, page: page, pageSize: pageSize);
  }

  /// 每日推荐（需登录）。
  Future<DailyRecommend> dailyRecommend() async {
    final api = await _api();
    final json = await api.dailyRecommend();
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    if (data == null) {
      throw StateError('每日推荐返回异常（status=${json['status']}）');
    }
    final result = DailyRecommend.fromKugouDirect(data);
    if (result.songs.isEmpty) {
      throw StateError('每日推荐为空');
    }
    return result;
  }

  /// 私人 FM（需登录）。最多返回 5 首，按 hash 去重。
  Future<List<Song>> personalFm({
    String? hash,
    String? songId,
    int? playtime,
    bool isOverplay = false,
  }) async {
    final api = await _api();
    final json = await api.personalRecommend(
      hash: hash,
      songId: songId,
      playtime: playtime,
      isOverplay: isOverplay,
    );
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    final list = data?['song_list'];
    if (list is! List) return const [];
    final songs = <Song>[];
    final seen = <String>{};
    for (final item in list.whereType<Map<String, dynamic>>()) {
      // FM 条目没有 sizable_cover，封面在 trans_param.union_cover，
      // 必须用 fromPersonalFm 而不是 fromDaily。
      final song = Song.fromPersonalFm(item);
      final identity = song.hash.isNotEmpty ? song.hash.toLowerCase() : song.id;
      if (identity.isEmpty || !seen.add(identity)) continue;
      songs.add(song);
      if (songs.length == 5) break;
    }
    return songs;
  }

  /// 当前账号 VIP 信息（需登录）。
  Future<UserVipInfo> vipDetail() async {
    final api = await _api();
    final json = await api.vipDetailRaw('all');
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    if (data == null) {
      throw StateError('VIP 查询返回异常（status=${json['status']}）');
    }
    return UserVipInfo.fromKugouUnion(data);
  }

  /// 云盘歌曲列表（需登录）。
  Future<CloudDriveResult> cloudDrive({int page = 1, int pageSize = 30}) async {
    final api = await _api();
    final json = await api.cloudListRaw(page: page, pageSize: pageSize);
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    if (data == null) {
      throw StateError('云盘返回异常（status=${json['status']}）');
    }
    final songs = asList(data['list'])
        .whereType<Map<String, dynamic>>()
        .map(CloudDriveSongMeta.fromJson)
        .where((item) => item.song.hash.isNotEmpty)
        .map((item) => item.song)
        .toList();
    return CloudDriveResult(info: CloudDriveInfo.fromJson(data), songs: songs);
  }

  /// 云盘歌曲直链（需登录）。
  Future<PlayUrl> cloudSongUrl(Song song) async {
    final api = await _api();
    final json = await api.cloudSongUrl(
      song.hash,
      albumAudioId: song.albumAudioId ?? '0',
      audioId: song.albumAudioId ?? '0',
      name: song.title,
    );
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    final url = '${data?['url'] ?? ''}';
    if (url.isEmpty) {
      throw StateError('云盘未返回播放地址');
    }
    return PlayUrl(url: url, hash: '${data?['hash'] ?? song.hash}');
  }

  // ---------------- 发现流（specialrec / musicadservice） ----------------

  /// 推荐歌单广场。
  Future<List<PlaylistSummary>> recommendedPlaylists(
      {int categoryId = 0, int page = 1}) async {
    final api = await _api();
    final json = await api.specialRecommend(
        categoryId: categoryId, page: page, pageSize: 30);
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final list = data['special_list'];
    if (list is! List) return const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(PlaylistSummary.fromRecommend)
        .where((item) => item.id.isNotEmpty)
        .toList();
  }

  /// 新歌速递。
  Future<List<Song>> topSongs({int rankId = 21608, int page = 1}) async {
    final api = await _api();
    final json = await api.newSongs(rankId: rankId, page: page, pageSize: 30);
    final list = json['data'];
    if (list is! List) return const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(Song.fromTopSong)
        .where((song) => song.hash.isNotEmpty)
        .toList();
  }

  /// 首页推荐卡（猜你喜欢/小众宝藏/潮流尝鲜/专属推荐）。
  Future<List<RecommendedSongCard>> recommendedSongCards() async {
    const definitions = [
      (3, '猜你喜欢'),
      (4, '小众宝藏佳作'),
      (5, '潮流尝鲜'),
      (6, 'VIP 专属推荐'),
    ];
    final api = await _api();
    final cards = await Future.wait(definitions.map((def) async {
      try {
        final json = await api.singleCardRecommend(def.$1);
        final data = (json['data'] as Map?)?.cast<String, dynamic>();
        if (data == null) return null;
        final card = RecommendedSongCard.fromJson(
            cardId: def.$1, title: def.$2, json: data);
        return card.songs.isEmpty ? null : card;
      } catch (error) {
        debugPrint('[KaMusic][kg] direct card ${def.$1} failed: $error');
        return null;
      }
    }));
    return cards.whereType<RecommendedSongCard>().toList();
  }

  /// 新碟上架。
  Future<List<TopAlbumItem>> topAlbums({int page = 1}) async {
    final api = await _api();
    final json = await api.mobileNewAlbum(page: page, pageSize: 30);
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final chn = data['chn'];
    if (chn is! List) return const [];
    return chn
        .whereType<Map<String, dynamic>>()
        .map(TopAlbumItem.fromJson)
        .where((album) => album.id.isNotEmpty)
        .toList();
  }

  /// 专辑商店（官方接口无分页，单轮约 10 项）。
  Future<List<AlbumShopItem>> albumShop() async {
    final api = await _api();
    final json = await api.albumShopClassify();
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final list = data['album_list'];
    if (list is! List) return const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AlbumShopItem.fromJson)
        .where((item) => item.mediaId > 0)
        .toList();
  }

  // ---------------- 电台（fm.service） ----------------

  /// 电台推荐。
  Future<List<FmStation>> fmRecommendedStations() async {
    final api = await _api();
    final json = await api.fmRcmdList();
    final list = json['data'];
    if (list is! List) return const [];
    return list
        .map((item) => item is Map ? FmStation.fromJson(Map<String, dynamic>.from(item)) : null)
        .whereType<FmStation>()
        .where((station) => station.id.isNotEmpty)
        .toList();
  }

  /// 电台分类。
  Future<List<FmClassGroup>> fmClassGroups() async {
    final api = await _api();
    final json = await api.fmClassSong();
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final list = data['class_list'];
    if (list is! List) return const [];
    return list
        .map((item) => item is Map ? FmClassGroup.fromJson(Map<String, dynamic>.from(item)) : null)
        .whereType<FmClassGroup>()
        .where((group) => group.stations.isNotEmpty)
        .toList();
  }

  /// 电台歌曲。
  Future<List<Song>> fmSongs(FmStation station,
      {int offset = -1, int size = 200}) async {
    final api = await _api();
    final json = await api.fmSongListOffset([
      (
        fmid: station.id,
        fmtype: station.type,
        offset: offset,
        size: size,
        singername: '',
      ),
    ]);
    final list = json['data'];
    if (list is! List) return const [];
    final pages = list
        .map((item) => item is Map ? FmSongPage.fromJson(Map<String, dynamic>.from(item)) : null)
        .whereType<FmSongPage>()
        .toList();
    return pages.expand((page) => page.songs).toList();
  }

  /// 电台图片。
  Future<Map<String, FmImage>> fmImages(List<String> fmids) async {
    final ids = fmids.where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const {};
    final api = await _api();
    final json = await api.fmInfo(ids);
    final list = json['data'];
    if (list is! List) return const {};
    return {
      for (final item in list.whereType<Map<String, dynamic>>())
        for (final image in [FmImage.fromKugouFmInfo(item)])
          if (image.fmid.isNotEmpty) image.fmid: image,
    };
  }

  // ---------------- 歌手页 / 青年VIP / 听歌上报 / 继续播放 ----------------

  /// 歌手详情。
  Future<ArtistDetail> artistDetail(String id) async {
    final api = await _api();
    final json = await api.authorDetail(id);
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    if (data == null) {
      throw StateError('歌手详情返回异常（status=${json['status']}）');
    }
    return ArtistDetail.fromJson(data, id: id);
  }

  /// 歌手歌曲（openapi，data 直接是 kmr 音频数组）。
  Future<List<Song>> artistAudios(String id,
      {int page = 1, int pageSize = 30, String sort = 'hot'}) async {
    final api = await _api();
    final json = await api.authorAudios(
      id,
      page: page,
      pageSize: pageSize,
      hot: sort == 'hot',
    );
    final data = json['data'];
    if (data is! List) return const [];
    return KgReadApi.parseKmrSongs(data);
  }

  /// 继续播放。
  Future<LatestListenResult> latestListenSongs({int pageSize = 30}) async {
    final api = await _api();
    final json = await api.latestListenSongsRaw(pageSize: pageSize);
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    if (data == null) return LatestListenResult.fromJson(const {});
    return LatestListenResult.fromJson(data);
  }

  /// 听歌时长上报（增量秒数）。
  Future<void> addListeningTime({int? dSec, int? diffSec}) async {
    final api = await _api();
    await api.gradeInfo(dSec: dSec, diffSec: diffSec);
  }

  /// 当月已领 VIP 记录。
  Future<VipReceiveHistory> vipReceiveHistory() async {
    final api = await _api();
    final json = await api.youthMonthRecord();
    final data = (json['data'] as Map?)?.cast<String, dynamic>();
    if (data == null) return VipReceiveHistory.fromJson(const {});
    return VipReceiveHistory.fromJson(data);
  }

  /// 领取当日 VIP（概念版权益，无资格时服务端拒绝）。
  Future<OneDayVipResult> dailyVip() async {
    final api = await _api();
    final json = await api.youthOneDayVip();
    return OneDayVipResult.fromJson(json);
  }

  /// 听歌升级 VIP 奖励。
  Future<UpgradeVipResult> upgradeVipReward() async {
    final api = await _api();
    final json = await api.youthUpgradeVip();
    return UpgradeVipResult.fromJson(json);
  }

  Future<PlayUrl> songUrl(Song song, {AudioQuality quality = AudioQuality.standard}) async {
    final api = await _api();
    debugPrint('[KaMusic][kg] resolve song=${song.title} album=${song.albumId} audio=${song.albumAudioId}');
    final audio = await _resolveAudio(api, song);
    debugPrint('[KaMusic][kg] picked hash=${audio.hash} audioId=${audio.albumAudioId}');
    final hash = audio.hash;
    var resolved = await api.streamUrl(
      hash,
      albumAudioId: audio.albumAudioId,
      token: _session.token,
      vipToken: _session.vipToken,
      vipType: _session.vipType,
      userId: _session.userid,
    );
    // 带登录态取不到时按匿名重试一次：免费曲匿名可取，
    // 失效 token 会被判为未验证，连免费曲也拿不到。
    if ((resolved == null || resolved.url.isEmpty) && _session.token.isNotEmpty) {
      debugPrint('[KaMusic][kg] retry anonymous');
      resolved = await api.streamUrl(hash, albumAudioId: audio.albumAudioId);
    }
    if (resolved == null || resolved.url.isEmpty) {
      debugPrint('[KaMusic][kg] stream null userid=${_session.userid} token=${_session.token.isNotEmpty}');
      throw StateError('直连未返回播放地址');
    }
    return PlayUrl(
      url: resolved.url,
      hash: hash,
      actualBr: resolved.bitrate > 0 ? resolved.bitrate : null,
      actualFormat: resolved.url.contains('.flac')
          ? 'flac'
          : (resolved.url.contains('.mp3') ? 'mp3' : null),
    );
  }

  /// 搜索给的是混音 hash 与混音 id；取流必须用专辑里的音频 hash + 对应 album_audio_id。
  Future<({String hash, String albumAudioId})> _resolveAudio(
      KgReadApi api, Song song) async {
    final albumId = song.albumId;
    final audioId = song.albumAudioId;
    if (albumId == null || albumId.isEmpty || audioId == null || audioId.isEmpty) {
      return (hash: song.hash, albumAudioId: song.albumAudioId ?? '');
    }
    try {
      final tracks = await api.albumSongs(albumId, pageSize: 50);
      debugPrint('[KaMusic][kg] album tracks=${tracks.length}');
      for (final t in tracks) {
        if (t.albumAudioId == audioId) {
          return (hash: t.hash, albumAudioId: t.albumAudioId ?? audioId);
        }
      }
      // album_audio_id 常与搜索结果不同（搜索给的是混音 id），退化为标题匹配。
      final want = _norm(song.title);
      for (final t in tracks) {
        if (_norm(t.title) == want) {
          return (hash: t.hash, albumAudioId: t.albumAudioId ?? audioId);
        }
      }
    } catch (error) {
      debugPrint('[KaMusic][kg] album lookup failed: $error');
    }
    return (hash: song.hash, albumAudioId: song.albumAudioId ?? '');
  }

  static String _norm(String text) =>
      text.replaceAll(RegExp(r'\s+'), '').toLowerCase();

  static final _rand = Random.secure();

  static String _hex(int length) {
    const chars = '0123456789abcdef';
    return List.generate(length, (_) => chars[_rand.nextInt(16)]).join();
  }

  static String _dev() {
    const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    return List.generate(16, (_) => chars[_rand.nextInt(chars.length)]).join();
  }
}
