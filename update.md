# KaMusic 更新日志（独立版本序列）

## v1.1.0

- 网易云服务地址支持自定义（设置 → 网络）：可指向自建 NeteaseCloudMusicApi，切换后无需重新编译；新增 `deploy/netease-api` 部署文件（docker compose + 说明 + 群晖 DS220+ 指引）。
- 新增酷狗侧镜像部署 `deploy/kugou-mirror`（B 路线）：nginx 反代上游 + 公共接口分级缓存（歌词 24h / 榜单 30m / 搜索 5m），登录与 `/song/url` 透传；配合 App 已有「API 服务器地址」切换即用。
- 新增服务端 API 说明文档（docs/api.md / docs/api.html）。

## v1.0.0

- KaMusic 首个独立版本：基于上游 KA Music（umr-xiaomai/kgka_Music_hl）分支，感谢原作者与社区贡献者。
- 应用更名 KaMusic，版本号与上游 3.4.x 脱钩，启用独立序列；更新检查改指向本仓库 GitHub Releases。
- 全新「樂」字应用图标（繁体字形，青色渐变）。
- 合并断连播放闸门（#190）、歌手专辑分页与热搜开关（#191）、网易云解析修复（#192）及其复审修复。

> 上游 KA Music 的历史更新日志请查看上游仓库：
> https://github.com/umr-xiaomai/kgka_Music_hl/blob/master/update.md
