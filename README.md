<p align="center">
  <img src="lib/assets/logo.png" alt="KA Music Logo" width="120" height="120" />
</p>

<h1 align="center">KA Music · 酷狗直连版</h1>

<p align="center">
  <strong>客户端直连酷狗官方服务器，不依赖中间服务器</strong>
  <br />
  Flutter 构建 · Material You 设计 · 酷狗协议栈内置在客户端
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.11.5+-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.11.5+-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Version-1.7.0-4CAF50" alt="Version" />
  <img src="https://img.shields.io/badge/Kugou-Direct-FF6B00" alt="Kugou Direct" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/Platform-Windows-0078D6?logo=windows&logoColor=white" alt="Windows" />
  <img src="https://img.shields.io/badge/Platform-Linux-FCC624?logo=linux&logoColor=black" alt="Linux" />
  <img src="https://img.shields.io/badge/Platform-macOS-000000?logo=apple&logoColor=white" alt="macOS" />
</p>

---

## 这个仓库是什么

KA Music 是一个 Flutter 编写的第三方音乐客户端。本仓库是它的**酷狗直连分支**：

- **酷狗音源**由客户端**直接与酷狗官方服务器通信**，签名、加密、登录、取流全部在本地完成，协议实现位于 [`lib/core/kg/`](lib/core/kg)，不再需要任何中转服务器；
- **网易云音源**仍走可自行替换的中转服务（默认 `wyy.music.api.hoilai.cn`，可在设置里改成自建的 NeteaseCloudMusicApi）；
- 直连通道**默认开启**，设置中保留「仅直连酷狗」开关，仅用于应急回退。

> 与原 fork（`kane250/KaMusic`）的关系：那条线已停止维护。本仓库为直连改造后的独立仓库，版本号自成一列（`1.x`），与上游 `3.x` 完全脱钩，不会出现「上游更新」误报。

---

## 架构

```mermaid
graph LR
  subgraph Client["KA Music 客户端"]
    UI["UI / Controllers"] --> API["MusicApi 门面"]
    API --> KG["lib/core/kg 酷狗协议栈"]
    API --> WYY["网易云中转客户端"]
    KG --> KGREQ["签名 + 加密 + 设备/会话"]
  end
  KGREQ --> GW["酷狗官方网关 / 取流服务"]
  WYY --> RELAY["网易云中转（可自建）"]
```

- **协议栈**：`kg_config`（身份常量、签名盐、域名表、风控头）、`kg_crypto`（MD5/AES/RSA/KRC 解码）、`kg_signer`（Default/V5/Web 三套签名）、`kg_transport`（请求构建，签名覆盖全部 query 与 body）、`kg_device` / `kg_session`（设备与登录态持久化）、`kg_login`（验证码登录、二维码登录、刷新）、`kg_read_api`（直连端点表 + 取流解析）、`kg_direct_client`（统一门面）。
- **取流**：`/v6/priv_url` 按专辑音频 hash 对齐返回 CDN 直链，客户端按用户选择的档位做「精确档 → 就近降档 → 向上兜底」选择。
- **登录**：手机号验证码，或酷狗 App 扫码（二维码）登录。全新手机号需先在酷狗官方 App 或 `kugou.com/reg/web` 完成首次注册。

---

## 功能

### 音乐播放
- 多音质切换：标准（128K）/ 高品质（320K）/ 无损（FLAC）
- 智能降级：播放失败自动降档重试，保证连续性
- 按网络自动降档：移动网络、蓝牙输出时无损自动降到 320K（可关）
- 下一首预取：起播后台解析下一首地址，切歌更跟手
- 后台播放、通知栏与锁屏控制
- 播放模式（列表 / 随机 / 单曲循环）、0.5x–3.0x 倍速
- 7 种均衡器预设、低音增强、定时停止

### 歌词
- KRC 逐字歌词高亮、翻译、罗马音
- 桌面端悬浮歌词窗口；歌词字体大小可调、双击跳转
- 本地歌曲：优先读同名 LRC 与内嵌时间歌词，缺失时联网匹配并缓存，可离线复用

### 搜索与发现
- 酷狗 + 网易云双源搜索、实时联想、热搜关键词
- 每日推荐、推荐歌单、FM 电台（推荐 / 分类）

### 音乐库
- 歌单创建 / 收藏 / 重命名 / 排序 / 批量删除 / 分享
- 收藏歌单直连读取（按歌单所有者 ID 走公开接口）
- 云盘、专辑商店、歌手详情与专辑列表
- 歌单导入：按 ID 导入、粘贴 QQ 音乐 / 网易云分享链接跨平台导入（含未匹配明细）
- 评论浏览

### 下载与缓存
- 并发下载、断点续传、进度追踪
- 播放缓存 LRU（有损 300MB / 无损 800MB 双池）
- 数据缓存 SWR 分级 TTL，容量可视化与清理

### 统计与个性化
- 播放历史（最近 500 首）、播放统计、最常听歌手 / 歌曲 Top 10
- 音质与预取埋点（本地保存，不上传）
- Material You 动态取色、深色模式、自定义背景、自定义 API 地址

---

## 音质与账号权益（实测结论）

| 账号权益 | 免费曲实际码率 | 320K / FLAC | VIP 曲 |
|---|---|---|---|
| 无会员 | 128K 明文直链 | 请求被服务端裁到 128K | 无直链（`privilege=5`） |
| svip / tvip（概念版会员） | 128K，且可能下发 `.mgg` 加密流 | 不提供 | 无直链 |
| dvip（豪华 VIP）/ qvip（音乐包） | 按权益提供 | 可用 | 按权益提供 |

要点：

- 音质上限由**账号权益**决定，不是客户端参数问题；`vip=0/1` 对结果没有影响。
- 本仓库**不解密** `.mgg` 加密流：检测到加密流时改走匿名取流拿明文 128K 兜底，这是取舍后的稳定方案。
- svip / tvip 是概念版的轻量会员，主打免广告、每日福利、听歌时长奖励，不含无损与付费曲库。

---

## 快速开始

### 环境要求

- Flutter SDK >= 3.11.5（Dart >= 3.11.5）
- Android SDK / Android Studio（打包 APK）
- 可选：桌面端对应平台的构建工具链

### 运行

```bash
git clone https://github.com/kane250/KaMusic-Direct.git
cd KaMusic-Direct

flutter pub get
flutter run                  # 自动选择设备
flutter run -d android
```

### 构建 Android 包

```bash
flutter build apk --release --target-platform android-arm64
```

产物：`build/app/outputs/flutter-apk/app-release.apk`。

CI 与发布资产统一使用 `KMD`（KugouMusicDirect）前缀命名：`KMD_android_v<版本>.apk`、`KMD_ios_unsigned_v<版本>.ipa`、`KMD_windows_x64_v<版本>.zip`。

签名密钥不进仓库，本地打包请在 `android/key.properties` 指向自己的 keystore；直接 `flutter run` 调试不需要。

### 环境变量

| 变量 | 说明 | 默认值 |
|---|---|---|
| `KA_MUSIC_API_BASE_URL` | 中转服务地址（仅应急回退与部分网易云辅助接口使用） | 空（酷狗走直连） |
| `KA_MUSIC_DEBUG_LYRICS` | 歌词调试日志 | `true` |

```bash
flutter run --dart-define=KA_MUSIC_API_BASE_URL=https://your-relay.example.com
```

---

## 测试

```bash
flutter test                      # 全量
dart analyze                      # 静态检查
```

直连相关用例集中在 `test/kg/`（签名、加密、取流档位、端点解析），另有播放器、歌词、歌单导入、下载、音质降级等回归用例。

---

## 项目结构

```
lib/
├── main.dart
├── config/app_config.dart        # 版本、缓存、中转地址、环境变量
├── core/
│   ├── api_client.dart           # HTTP 会话、重试
│   └── kg/                       # 酷狗直连协议栈
│       ├── kg_config.dart        # 身份常量、签名盐、域名、风控头
│       ├── kg_crypto.dart        # MD5 / AES / RSA / KRC
│       ├── kg_signer.dart        # Default / V5 / Web 签名
│       ├── kg_transport.dart     # 请求构建与签名
│       ├── kg_device.dart        # 设备标识
│       ├── kg_session.dart       # 登录态
│       ├── kg_login.dart         # 验证码 / 二维码登录
│       ├── kg_read_api.dart      # 直连端点表与取流解析
│       └── kg_direct_client.dart # 统一门面
├── controllers/                  # Auth / Player / Download / Theme
├── models/
├── services/                     # MusicApi、缓存、下载、播放服务、歌词……
└── ui/                           # pages / widgets / 主题
```

---

## 版本序列

本 fork 使用独立版本号 `major.minor.patch` + 5 位构建号（`major*10000 + minor*100 + patch`），与应用内更新检查解耦：

- 当前：`1.7.0`（构建号 `10700`）
- 历史：v1.3.x → 歌单与直连基建；v1.4.x → 音质降级识别；v1.5.0 → 网络/蓝牙自动降档；v1.6.0 → 下一首预取、无损缓存独立限额、本地埋点；v1.7.0 → 直连收尾与 VIP 页完善。

完整变更见 [update.md](update.md)，直连协议与开发过程记录见 [docs/项目信息整理.md](docs/项目信息整理.md)。

---

## 已知限制

- **VIP 曲与高码率受账号权益限制**，见上文音质表；客户端不会绕过付费权益。
- **`.mgg` 加密流不解密**，走匿名明文 128K 兜底。
- **新号注册**必须走酷狗官方渠道，客户端只做登录。
- **Android 为主要验证平台**；Windows / Linux / macOS / Web 构建目录保留，但未做完整回归。
- 协议随官方服务端调整可能失效，失效时可用设置里的回退开关临时切回中转。

---

## 致谢与声明

- 上游：[umr-xiaomai/kgka_Music_hl](https://github.com/umr-xiaomai/kgka_Music_hl)（界面与大部分业务功能源自上游 fork）。
- 本项目仅供学习交流，请勿用于商业用途；使用需自备酷狗账号，请遵守对应平台的服务条款。

<p align="center">
  <sub>Made with XiaoMai and Flutter</sub>
</p>
