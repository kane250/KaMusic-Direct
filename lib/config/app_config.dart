import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  const AppConfig._();

  static const appName = 'KaMusic';

  /// 本 fork 的独立版本序列：`major.minor.patch` + 5 位构建号
  /// （major*10000 + minor*100 + patch），与上游 3.4.x 完全脱钩。
  static const appVersion = '1.7.0';
  static const appVersionCode = '10700';

  /// 独立版本化构建：关闭上游更新检查，避免拿上游 3.4.x 与本 fork
  /// 的 1.x 比较而持续提示「发现新版本」。
  static const selfVersioned = true;

  /// 酷狗中转已删净：不再提供默认中间服务器地址（2026-12-09 决策②）。
  /// 该值仅作历史配置兼容展示，任何酷狗请求都不会使用它。
  static const _defaultApiBaseUrl = '';
  static const _customBaseUrlKey = 'settings.custom_api_base_url';

  /// 网易云系（wyy）默认服务地址；可自建 NeteaseCloudMusicApi 后替换。
  static const _defaultWyyBaseUrl = 'https://wyy.music.api.hoilai.cn';
  static const _customWyyBaseUrlKey = 'settings.custom_wyy_base_url';

  static const apiBaseUrl = String.fromEnvironment(
    'KA_MUSIC_API_BASE_URL',
    defaultValue: _defaultApiBaseUrl,
  );

  static const debugLyrics = bool.fromEnvironment(
    'KA_MUSIC_DEBUG_LYRICS',
    defaultValue: true,
  );

  // ===== 缓存与下载配置 =====
  /// 数据缓存目录名 / 下载目录名 / 播放缓存目录名
  static const cacheDirName = 'ka_music_cache';
  static const downloadDirName = 'KaMusic';
  static const playCacheDirName = 'ka_music_play_cache';

  /// 数据缓存 TTL（分级）
  static const homeCacheTtl = Duration(minutes: 30); // 首页推荐
  static const playlistDetailTtl = Duration(hours: 24); // 歌单/专辑详情
  static const userProfileTtl = Duration(hours: 24); // 用户信息+歌单列表

  /// 播放缓存大小上限（超过则按 LRU 清理），下载不设上限（用户主动管理）
  static const playCacheMaxBytes = 300 * 1024 * 1024; // 300MB（有损缓存池）

  /// 无损播放缓存独立预算（P2）。无损单曲 30~50MB，与有损共用 300MB
  /// 会把有损缓存挤空，因此单独给一池、独立淘汰。
  static const playLosslessCacheMaxBytes = 800 * 1024 * 1024; // 800MB

  /// 下载并发数
  static const maxConcurrentDownloads = 3;

  /// User-configured API base URL override. When non-null, takes precedence
  /// over the compile-time `apiBaseUrl`.
  static String? _customBaseUrl;

  /// The effective API base URL (custom if set, otherwise the default).
  static String get effectiveBaseUrl => _customBaseUrl ?? apiBaseUrl;

  /// Whether the user has set a custom API base URL.
  static bool get hasCustomBaseUrl => _customBaseUrl != null;

  /// The custom API base URL, or null if using the default.
  static String? get customBaseUrl => _customBaseUrl;

  /// The default (built-in) API base URL.
  static String get defaultApiBaseUrl => apiBaseUrl;

  /// Load the custom API base URL from persistent storage.
  static Future<void> loadCustomBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_customBaseUrlKey);
    if (stored != null && stored.trim().isNotEmpty) {
      _customBaseUrl = stored.trim();
    }
  }

  /// Save a custom API base URL. Pass `null` or empty to reset to default.
  static Future<void> saveCustomBaseUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed == apiBaseUrl) {
      _customBaseUrl = null;
      await prefs.remove(_customBaseUrlKey);
    } else {
      _customBaseUrl = trimmed;
      await prefs.setString(_customBaseUrlKey, trimmed);
    }
  }

  static Uri apiUri(String path, [Map<String, Object?> query = const {}]) {
    final base = Uri.parse(effectiveBaseUrl);
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final normalizedBasePath = base.path.endsWith('/')
        ? base.path
        : '${base.path}/';

    return base.replace(
      path: '$normalizedBasePath$cleanPath',
      queryParameters: {
        for (final entry in query.entries)
          if (entry.value != null && entry.value.toString().isNotEmpty)
            entry.key: entry.value.toString(),
      },
    );
  }

  // ===== 网易云（wyy）服务地址 =====
  static String? _customWyyBaseUrl;

  /// 生效的网易云服务地址（自定义优先）。
  static String get effectiveWyyBaseUrl =>
      _customWyyBaseUrl ?? _defaultWyyBaseUrl;

  static bool get hasCustomWyyBaseUrl => _customWyyBaseUrl != null;

  static String? get customWyyBaseUrl => _customWyyBaseUrl;

  static String get defaultWyyBaseUrl => _defaultWyyBaseUrl;

  /// 启动时从持久化存储恢复自定义 wyy 地址。
  static Future<void> loadCustomWyyBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_customWyyBaseUrlKey);
    if (stored != null && stored.trim().isNotEmpty) {
      _customWyyBaseUrl = stored.trim();
    }
  }

  /// 保存自定义 wyy 地址；传 null/空恢复默认。
  static Future<void> saveCustomWyyBaseUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed == _defaultWyyBaseUrl) {
      _customWyyBaseUrl = null;
      await prefs.remove(_customWyyBaseUrlKey);
    } else {
      _customWyyBaseUrl = trimmed;
      await prefs.setString(_customWyyBaseUrlKey, trimmed);
    }
  }

  /// 拼接网易云服务地址下的完整 URI（与 [apiUri] 同样的归一化规则）。
  static Uri wyyUri(String path, [Map<String, Object?> query = const {}]) {
    final base = Uri.parse(effectiveWyyBaseUrl);
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final normalizedBasePath = base.path.endsWith('/')
        ? base.path
        : '${base.path}/';

    return base.replace(
      path: '$normalizedBasePath$cleanPath',
      queryParameters: {
        for (final entry in query.entries)
          if (entry.value != null && entry.value.toString().isNotEmpty)
            entry.key: entry.value.toString(),
      },
    );
  }
}
