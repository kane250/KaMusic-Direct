import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/music_models.dart';
import 'kg_config.dart';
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
  static const searchSuggest = KgEndpoint(KgConfig.hostGateway, '/v2/getSearchTip',
      router: 'searchtip.kugou.com');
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

  /// 搜索联想词。
  Future<List<String>> searchSuggest(String keyword) async {
    final json = await _get(KgEndpoints.searchSuggest, {'keyword': keyword});
    final list = json['data'];
    if (list is! List) return const [];
    final hints = <String>[];
    for (final group in list.whereType<Map>()) {
      final records = group['RecordDatas'];
      if (records is List) {
        for (final r in records.whereType<Map>()) {
          final hint = '${r['HintInfo'] ?? ''}';
          if (hint.isNotEmpty) hints.add(hint);
        }
      }
    }
    return hints;
  }

  Future<Map<String, dynamic>> _get(
      KgEndpoint ep, Map<String, String> params) async {
    final req = KgRequestBuilder.build(
      baseUrl: ep.host,
      path: ep.path,
      identity: identity,
      params: params,
      router: ep.router,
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
        albumAudioId: item['AlbumAudioID']?.toString(),
        duration: (item['Duration'] as num?) == null
            ? null
            : Duration(seconds: (item['Duration'] as num).toInt()),
        coverUrl: null,
      ));
    }
    return songs;
  }
}
