# KaMusic 服务端 API 说明

> 覆盖 `https://music.api.hoilai.cn`（酷狗系）与 `https://wyy.music.api.hoilai.cn`（网易云系）。
> 内容依据：2026-12-07 实测（curl 逐接口探测）+ 客户端源码 `lib/services/music_api.dart` / `lib/core/api_client.dart`。
> 注意：`music.api.haolai.cn`（少一个 i）无解析服务，为笔误域名。

## 1. 服务概览

| 主机 | 角色 | 鉴权 |
|---|---|---|
| `music.api.hoilai.cn` | 酷狗系数据代理，40+ 接口（HTTP 自动 301 跳 HTTPS） | 公共接口匿名可用；用户态接口与 `/song/url` 需登录会话 |
| `wyy.music.api.hoilai.cn` | 网易云系代理（NeteaseCloudMusicApi 风格，4 个接口） | 全部免登录，与酷狗会话完全隔离 |
| `download.hoilai.cn` | 上游 APK 分发（`/apk/kgmusic/...`） | 无 |

## 2. 通用约定

- **响应包络**：多数接口返回 `{status, error_code, data, extra, total}`；部分接口直接返回裸数组（`/search`、`/album/songs`、`/privilege/lite` 等）。客户端 `ApiClient.unwrapData` 会剥掉顶层 `data` 字段再交给业务层。
- **请求头**（酷狗系，登录后）：`X-Kg-Session-Id: <token 或 sessionId>`、`t1: <t1 凭证>`。
- **会话滚动**：服务端可在响应头 `x-kg-session-id` 下发新会话 ID，客户端自动记录。
- **自动重试**：连接超时与 5xx 指数退避重试（500ms、1s，共 2 次）；4xx 与格式异常不重试。
- **错误风格（三种并存）**：
  ```json
  {"status":0,"msg":"...","errorCode":50002}
  {"errcode":20028,"error":"本次请求需要验证"}
  {"error_code":30003,"errmsg":"rankid不存在"}
  ```

## 3. 鉴权与登录流程

| 步骤 | 接口 | 说明 |
|---|---|---|
| ① 发送验证码 | `POST /captcha/sent`（body: `mobile`） | 短信验证码 |
| ② 登录 | `POST /login/cellphone`（body: `mobile, code, userId?`） | 手机号+验证码；返回 token / t1 / userId；同一手机号绑定多账号时返回 `accounts` 列表，需带 `userId` 重发请求选择账号 |
| 扫码登录 | `GET /login/qr/key` → `GET /login/qr/check?key=` | 取二维码 → 轮询扫码状态 |
| 凭证刷新 | `POST /login/token`（query: `token, userid`） | 刷新 token/t1 |
| 退出 | `POST /login/logout` | — |

## 4. 酷狗系接口明细

### 4.1 搜索

| 接口 | 方法 | 参数 | 说明 |
|---|---|---|---|
| `/search` | GET | `keywords, page, pagesize, type` | `type=song`：单曲数组（FileHash/SingerName/AlbumID/Duration/Bitrate/ExtName…）；`type=album`：专辑数组（albumid/albumname/songcount/publish_time/img）；**`type=artist` 不支持**（实测 500/404） |
| `/search/hot` | GET | — | 分组热搜（热搜榜/飙升榜等），`list[].keywords[]`（keyword/reason/type/icon） |
| `/search/suggest` | GET | `keywords` | 联想词（`data[].RecordDatas[].HintInfo`，含 Hot 热度） |
| `/search/lyric` | GET | `keywords` | 歌词检索候选，返回 `candidates[].{id, accesskey}` 供 `/lyric` 使用 |

### 4.2 歌曲 / 专辑 / 歌手

| 接口 | 参数 | 说明 |
|---|---|---|
| `/song/url` | `hash, quality(128\|320\|flac), album_id, album_audio_id` | 播放直链解析。**匿名一律 `errcode:20028 本次请求需要验证`，须登录会话** |
| `/privilege/lite` | `hash, album_id` | 歌曲权限/音质信息（level/quality 等），返回数组 |
| `/song/climax` | `hash` | 副歌区间：`data[].{start_time, end_time}`（毫秒） |
| `/album/detail` | `id` | 专辑详情（简介/语言/发行信息） |
| `/album/songs` | `id, page, pagesize` | 专辑曲目（`audio_info.hash/duration`、`album_info.cover`），裸数组 |
| `/artist/detail` | `id` | 歌手资料（生日/头像/MV 数/拼音/专辑数） |
| `/artist/audios` | `id, page, pagesize, sort=new` | 歌手作品分页，**含 `total` + `extra.page_total` 分页元数据** |

### 4.3 榜单 / 歌单 / 推荐

| 接口 | 参数 | 说明 |
|---|---|---|
| `/rank/list` | `page` | 榜单列表（rankid/rankname/classify/前三首预览） |
| `/rank/audio` | `rankid, page, pagesize` | 榜单曲目分页（含 `total`） |
| `/top/song` | `type, page` | 分类歌曲榜；**type 必须传榜单真实 id（如 21608）**，传 1 报 `error_code:30003` |
| `/top/playlist` | `category_id, page` | 歌单广场；`category_id=0` 有效，无效 id 返回空 |
| `/top/album` | `page, pagesize` | 新碟上架 |
| `/top/card` | `card_id` | 首页卡片装修配置（OlexpIds） |
| `/playlist/detail` | `ids` | 歌单详情 |
| `/playlist/track/all` | `id, page, pagesize` | 歌单曲目；无效 id 返回 `error_code:20010` |
| `/playlist/similar` | `ids` | 相似歌单 |
| `/recommend/songs` | — | 每日推荐（匿名可用，30 首） |

### 4.4 歌词 / 评论 / 歌单操作

| 接口 | 参数 | 说明 |
|---|---|---|
| `/lyric` | `id, accesskey, fmt=krc, decode=true` | 返回 `rawContent` / `decodedContent`（Base64 的 KRC）。**`decode` 必须为 `true`，传 `1` 会 400** |
| `/comment/music` | `mixsongid, page, pagesize` | 歌曲评论；mixsongid 不正确返回「参数错误」 |
| `POST /playlist/del` | `listid` | 删除自建歌单（需登录） |

### 4.5 私人 FM / 电台

| 接口 | 参数 | 说明 |
|---|---|---|
| `/fm/class` | — | 电台分类（classid/fmname/多尺寸封面） |
| `/fm/recommend` | — | 电台推荐 |
| `/fm/songs` | `fmid, type, offset, size` | 电台曲目 |
| `/fm/image` | `fmid` | 电台封面 |
| `/personal/fm` | `mode, songPoolId, hash, songid, playtime, action, isOverplay, remainSongCnt` | 私人 FM 拉取与行为反馈（需登录） |

### 4.6 用户 / 云盘 / VIP / 其他

| 接口 | 参数 | 说明 |
|---|---|---|
| `/user/detail` | — | 用户资料（需登录） |
| `/user/playlist` | `page, pagesize` | 自建与收藏歌单（需登录） |
| `/user/vip/detail` | — | VIP 状态（需登录） |
| `/user/cloud` | `page, pagesize` | 云盘歌曲列表（需登录） |
| `/user/cloud/url` | `hash, album_audio_id, audio_id, name` | 云盘播放地址（需登录） |
| `/youth/day/vip` `/youth/day/vip/upgrade` `/youth/month/vip/record` | — | 青春版 VIP 每日领取 / 升级 / 月度记录（需登录） |
| `POST /listen/timeadd` | — | 上报听歌时长（需登录） |
| `/mobile/app/versions/latest` | `platform=android` | 上游版本信息（实测 3.4.0/340，APK 在 download.hoilai.cn）。**KaMusic 已改查本仓库 GitHub Releases** |

## 5. 网易云系接口（wyy.music.api.hoilai.cn）

全部免登录；客户端用独立通道（`getRaw` / `getRawEnvelope`）访问，**不携带也不回写酷狗会话**。

| 接口 | 参数 | 说明 |
|---|---|---|
| `/search` | `keywords, limit, offset, type=1` | 检索（官方结构 `result.songs[]`：id/name/ar/al） |
| `/song/detail` | `ids`（逗号分隔） | 批量详情；`fee`（0 免费 / 1 VIP / 4 购 Album / 8 无版权）是 VIP 角标数据源 |
| `/song/url` | `id, br(128000\|320000\|999000)` | `{code, data:[{id, url, br, size, md5, fee, freeTrialInfo}]}`；免费曲返回 `music.126.net` CDN 直链；VIP/版权曲 `url:null, code:404`；`freeTrialInfo.{start,end,fragmentType}` 表示试听片段 |
| `/lyric` | `id` | `lrc.lyric` / `tlyric.lyric` 原文与翻译 |

## 6. 错误码速查

| 码 | 场景 | 含义 / 处理 |
|---|---|---|
| `20028` | `/song/url` | 本次请求需要验证 → 需登录会话 |
| `20010` | `/playlist/track/all` | get other list file fail → 歌单 id 无效/不可见 |
| `30003` | `/top/song` | rankid 不存在 → type 应传榜单真实 id |
| `50002` | 代理内部 | 上游接口 404 等内部错误（如 `type=artist`） |
| 参数错误 | `/comment/music` | mixsongid 不正确 |
| HTTP 400 | `/lyric` | `decode` 取值非法（须 `true`） |

## 7. 注意事项（分页与差异）

1. **分页元数据位置不统一**：`/artist/audios` 有 `total + extra.page_total`；`/top/playlist` 只有 `has_next`；`/search` 无元数据。客户端 `ArtistAlbumPage` 采用三级判定：优先 `extra.page_total` → 其次 `total` → 回退「过滤前满页」。
2. **`/song/url` 是唯一硬性需登录的播放接口**：匿名可搜索、浏览、取歌词，点播放才要求验证。
3. 网易云代理响应不更新 `ApiClient.sessionId`（`getRaw`/`getRawEnvelope` 均 `updateSession:false`），避免污染酷狗登录态。
4. 根路径无文档（404），本清单即唯一参考。

## 8. 示例请求

```bash
B=https://music.api.hoilai.cn

# 热搜
curl "$B/search/hot"

# 搜索单曲（晴天，前 2 条）
curl "$B/search?keywords=%E6%99%B4%E5%A4%A9&page=1&pagesize=2&type=song"

# 歌手作品分页（周杰伦，含分页元数据）
curl "$B/artist/audios?id=3520&page=1&pagesize=30&sort=new"

# 副歌区间
curl "$B/song/climax?hash=DBC0207490EB51153EF933EF5A7E98E4"

# 歌词（id/accesskey 来自 /search/lyric）
curl "$B/lyric?id=652770770&accesskey=<KEY>&fmt=krc&decode=true"

# 网易云：免费曲直链 / VIP 曲判定
curl "https://wyy.music.api.hoilai.cn/song/url?id=<ID>&br=128000"
```

## 9. 自部署 / 本地实现探讨

四个可行方向（B 镜像与网易云自部署已落地为部署文件）：

| 方向 | 可行性 | 关键依赖 |
|---|---|---|
| 网易云侧自部署 | **已支持（v1.1.0 起）**：deploy/netease-api 一条命令自建（含群晖 DS220+ 专属指引 `synology-ds220.md`）；App「设置 → 网络 → 网易云服务地址」即可切换，无需重编 | 自建服务需保持同构响应（CDN 白名单/试听判定仍在客户端） |
| 酷狗侧镜像（治标） | **已支持（v1.1.0 起）**：deploy/kugou-mirror——nginx 反代上游，公共接口分级缓存（歌词 24h / 榜单 30m / 搜索 5m），登录与 `/song/url` 透传；App「设置 → 网络 → API 服务器地址」切换 | 依赖上游存活；不能脱离 hoilai.cn |
| 酷狗侧代理自实现 | **中**：公共接口（搜索/榜单/专辑/歌词）社区有成熟逆向实现可参考；`/song/url` 的签名与 20028 验证、登录态是硬点 | 自建 ASP.NET/Node 适配层，把本仓库 40 个端点契约映射过去 |
| 本地曲库（零外网） | **高但范围有限**：App 已支持本地/云盘来源；想要在线目录体验需引入 Subsonic/Navidrome 类服务并适配协议 | 客户端新增音源适配器 |

---
*本文档由 KaMusic 客户端源码与 2026-12-07 实测整理；上游历史与字段微调请以服务端实际返回为准。*
