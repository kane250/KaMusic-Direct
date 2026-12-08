# KaMusic 更新日志（独立版本序列）

## v1.3.1

- 修复：会话内自然播完一首歌后，断连兜底与来电自动恢复失效的问题（合入上游复审修复 markPlaybackStarted：起播确认后清除 completion/interruption 陈旧归因，cherry-pick 自 umr-xiaomai 评审提交）。

## v1.3.0

- 小部件：点击任意区域直达播放页；收藏图标与系统媒体通知同款（视觉统一）；收藏仍为后台切换，不拉起 App。
- 底部悬浮唱片（MiniPlayer/首页）收藏角标放大至 26dp 并外移到 CD 边缘，点按热区更大、不再与进度环粘连。
- UI 一致性：收藏图标、交互守卫（登录态/音源校验/失败回滚）在三处入口（列表/角标/通知/小部件）完全一致。

## v1.2.0

- 新增桌面小部件（三种形态）：4x1 紧凑播放条、4x2 正在播放、4x4 大卡。
  - 展示封面/歌名/歌手/专辑/进度，支持上一首/播放暂停/下一首/收藏；
  - 点击封面或标题打开播放页，点击空白打开 App；
  - 控制复用系统媒体按键，拔耳机拦截、焦点规则等与 App 内一致；
  - 深色玻璃风（半透明深蓝圆角 + 青色强调）。
- 小部件状态由 App 推送（状态变化即时 + 播放中每 15 秒补进度），App 被系统杀死后保留最后状态。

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
