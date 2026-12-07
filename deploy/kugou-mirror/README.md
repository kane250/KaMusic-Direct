# 酷狗侧镜像（KaMusic B 路线）

nginx 反代 `music.api.hoilai.cn`：**公共只读接口本地缓存**（上游抖动/限流时兜底），
**登录、验证码、用户态、`/song/url`、上报一律透传**。治标路线——仍依赖上游存活，
不能脱离 hoilai.cn，但日常浏览流量大部分命中本地缓存，上游故障时已缓存内容可继续用
（`proxy_cache_use_stale`）。

## 1. 快速开始

```bash
cd deploy/kugou-mirror
docker compose up -d
```

验证（连打两次，第二次应 `X-Cache-Status: HIT`）：

```bash
curl -i "http://127.0.0.1:8080/healthz"
curl -i "http://127.0.0.1:8080/search/hot"          # MISS
curl -i "http://127.0.0.1:8080/search/hot"          # HIT
```

## 2. 缓存策略

| 分组 | 端点 | TTL |
|---|---|---|
| 长缓存 | `/lyric` `/search/lyric` `/song/climax` `/artist/detail` `/album/detail` `/album/shop` `/playlist/detail` `/playlist/similar` | 24h |
| 中缓存 | `/search/hot` `/rank/list` `/top/*` `/fm/class` `/recommend/songs` `/mobile/app/versions/*` | 30m |
| 短缓存（默认） | `/search` `/search/suggest` `/rank/audio` `/playlist/track/all` `/artist/audios` `/album/songs` `/comment/music` `/fm/songs` 及其它 GET | 5m |
| 透传（不缓存） | `/login/*` `/captcha/*` `/user/*` `/personal/fm` `/listen/*` `/youth/*` `/song/url` `/privilege/*` `/fm/image` 与所有 POST | — |

补充规则：

- **带 `X-Kg-Session-Id` 的请求一律绕过缓存**（用户态数据因人而异，也避免串会话）；
- **缓存接口隐藏响应里的 `x-kg-session-id`**，防止多客户端共用同一份匿名会话；透传接口保留该头（App 的 `ApiClient` 依赖它滚动会话）；
- 上游 5xx/超时时回退旧缓存（`use_stale`）并后台刷新（`background_update`）。

## 3. KaMusic 切换

App → 设置 → 网络 → **API 服务器地址** → 填 `http://<主机IP>:8080` → 保存重启生效。
「恢复默认」即回到 `music.api.hoilai.cn`。仅影响酷狗系接口；网易云走 `deploy/netease-api`。

## 4. 群晖 DS220+ 部署

与 netease-api 同套路（详见 `../netease-api/synology-ds220.md`，此处仅列差异）：

```bash
ssh -p 25000 <用户名>@<NAS_IP>
sudo mkdir -p /volume1/docker/kugou-mirror
# 把本目录的 docker-compose.yml 与 nginx.conf 拷入该目录（scp/File Station 均可）
cd /volume1/docker/kugou-mirror
sudo docker compose up -d
```

- 端口：`8080`；防火墙仅放行局域网网段，**不要映射公网**；
- 图形界面方式：Container Manager → 项目 → 上传 compose（注意同时上传 `nginx.conf`，保持同目录相对路径挂载）。

## 5. 运维

```bash
# 看日志（含每次请求的 X-Cache-Status 不在日志里，用 -i 调试）
sudo docker logs -f --tail 100 kugou-mirror

# 清空缓存
sudo docker exec kugou-mirror sh -c "rm -rf /var/cache/nginx/kugou/*"
sudo docker exec kugou-mirror nginx -s reload

# 上游换 IP / DNS 失效时重启容器重新解析
sudo docker compose restart
```

## 6. 已知限制

- **依赖上游存活**：透传接口（登录、`/song/url`）在上游宕机时同样不可用；
  已缓存内容可继续读（stale）。
- 上游换 IP 后需 `docker compose restart`（nginx 启动时解析域名）。
- 本配置未在本仓库 CI 环境实测（无 Docker），首次启动若报 nginx 配置错误，
  `docker logs kugou-mirror` 会给出具体行号，按提示微调即可。
- 仅供个人自用；请遵守相关服务条款。
