import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../models/app_version.dart';
import '../models/music_models.dart' as models;
import 'music_api.dart';

/// 更新检查服务。
///
/// - [AppConfig.selfVersioned]（独立版本序列）时，检查本 fork 仓库
///   `kane250/kgka_Music_hl` 的 GitHub Releases，与本地 1.x 序列比较；
/// - 否则沿用上游服务端版本接口。
class AppUpdateService {
  AppUpdateService(this._api);

  final MusicApi _api;

  static bool get isSupportedPlatform {
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  Future<AppVersionInfo?> checkForUpdate() async {
    if (!isSupportedPlatform) {
      return null;
    }
    if (AppConfig.selfVersioned) {
      return _checkForkRelease();
    }

    final latest = await _api.latestAppVersion(AppUpdatePlatform.android);
    if (!latest.isNewerThanCurrent) {
      return null;
    }
    return latest;
  }

  /// 独立版本序列：读取 GitHub Releases 的最新 tag（v1.0.1 形式），
  /// 与本地 [AppConfig.appVersion] 按同一规则换算成构建号后比较。
  Future<AppVersionInfo?> _checkForkRelease() async {
    final release = await _fetchForkRelease();
    if (release == null) return null;

    final tag = models.asString(release['tag_name'])?.trim() ?? '';
    final name = tag.startsWith('v') ? tag.substring(1) : tag;
    if (name.isEmpty) return null;

    final code = forkVersionCode(name);
    if (code <= normalizedVersionCode(AppConfig.appVersionCode)) {
      return null;
    }

    final assets = models.asList(release['assets']);
    String downloadUrl = models.asString(release['html_url']) ?? '';
    String? apkUrl;
    for (final asset in assets.reversed) {
      final map = asset;
      if (map is! Map<String, dynamic>) continue;
      final url = models.asString(map['browser_download_url']) ?? '';
      final assetName = models.asString(map['name']) ?? '';
      if (url.isEmpty || !assetName.toLowerCase().endsWith('.apk')) continue;
      apkUrl = url;
      // 优先 arm64 安装包。
      if (assetName.toLowerCase().contains('arm64')) break;
    }
    if (apkUrl != null) downloadUrl = apkUrl;
    if (downloadUrl.isEmpty) return null;

    final publishedAt = models.asString(release['published_at']);
    return AppVersionInfo(
      platform: AppUpdatePlatform.android.apiValue,
      versionName: name,
      versionCode: code,
      updateContent: models.asString(release['body']) ?? '',
      downloadUrl: downloadUrl,
      forceUpdate: false,
      releaseDate: publishedAt == null ? null : DateTime.tryParse(publishedAt),
    );
  }

  Future<Map<String, dynamic>?> _fetchForkRelease() async {
    // 无 Release（404）或网络异常都按「暂无更新」处理。
    try {
      return await _api.latestForkRelease();
    } catch (_) {
      return null;
    }
  }

  /// fork 版本号 -> 构建号：major*10000 + minor*100 + patch。
  static int forkVersionCode(String version) {
    final parts = version
        .split(RegExp(r'[.+-]'))
        .where((part) => part.isNotEmpty)
        .toList();
    int code = 0;
    for (var i = 0; i < 3 && i < parts.length; i++) {
      final value = int.tryParse(parts[i]) ?? 0;
      if (value < 0) return 0;
      code += value * (i == 0 ? 10000 : i == 1 ? 100 : 1);
    }
    return code;
  }

  Future<void> downloadAndInstall(AppVersionInfo version) async {
    if (!version.hasDownloadUrl) {
      throw StateError('更新包下载地址为空');
    }

    final uri = Uri.tryParse(version.downloadUrl);
    if (uri == null) {
      throw StateError('更新包下载地址无效');
    }

    final success = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!success) {
      throw StateError('无法在浏览器中打开下载链接');
    }
  }
}
