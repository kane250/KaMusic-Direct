# 自建网易云 API（KaMusic A 路线）

KaMusic 的网易云音源默认走 `wyy.music.api.hoilai.cn`。本目录提供一套
[NeteaseCloudMusicApi](https://gitcode.com/gh_mirrors/ne/NeteaseCloudMusicApi)（Node/Express，开源）的自建部署，
配合 App 内「设置 → 网络 → 网易云服务地址」即可整体切换，无需重新编译。

> **群晖 NAS 部署**：见 [synology-ds220.md](synology-ds220.md)（DSM 7.x / Container Manager 专用指引）。

## 1. 启动

```bash
cd deploy/netease-api
docker compose up -d
```

默认监听 `0.0.0.0:3000`。验证：

```bash
curl "http://<主机IP>:3000/search?keywords=%E6%99%B4%E5%A4%A9&limit=1&type=1"
curl "http://<主机IP>:3000/song/url?id=<歌曲ID>&br=128000"
```

> 镜像不可用或需要固定版本时，可克隆 NeteaseCloudMusicApi 源码后用其自带
> Dockerfile 自行构建：`docker build -t netease-api .`，再把 compose 里的
> `image:` 换成 `build: .`。

## 2. 在 KaMusic 中切换

1. 打开 App：设置 → 网络 → **网易云服务地址**；
2. 填入自建地址，如 `http://192.168.1.10:3000`（手机与服务需同网段；
   公网访问请自行加 HTTPS 反代）；
3. 保存后**重启 App** 生效；留空或点「恢复默认」即回到 wyy.music.api.hoilai.cn。

切换只影响网易云音源（搜索 / 详情 / 直链解析 / 歌词），酷狗系接口与登录态不受影响。

## 3. 接口对照（App 依赖的 4 个）

| App 用途 | 端点 |
|---|---|
| 搜索 | `GET /search?keywords=&limit=&offset=&type=1` |
| 批量详情（fee=VIP 角标） | `GET /song/detail?ids=` |
| 播放/下载直链 | `GET /song/url?id=&br=`（128000/320000/999000） |
| 歌词（原文+翻译+音译） | `GET /lyric?id=` |

App 侧对返回 URL 做网易云 CDN 白名单校验（`music.126.net` 等）并拒绝
试听片段（`freeTrialInfo`），自建服务需保持同样的响应结构。

## 4. 注意

- 仅供个人学习与自用；请遵守网易云相关服务条款，勿对外提供服务。
- 免登录解析一般返回 128k；更高码率与部分曲目可用性取决于上游策略。
