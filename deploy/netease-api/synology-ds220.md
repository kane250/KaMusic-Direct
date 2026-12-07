# 群晖 DS220+ 部署自建网易云 API

针对 KaMusic A 路线（`deploy/netease-api`）在群晖 DS220+（DSM 7.x，x86_64）上的落地指引。
DS220+ 是 Intel Celeron J4025（64 位），可直接运行 `binaryify/netease_cloud_music_api` 官方镜像，无需自构建。

## 0. 前提

| 项 | 要求 | 位置 |
|---|---|---|
| DSM 版本 | 7.0+ | 控制面板 → 信息中心 |
| 容器套件 | **Container Manager**（旧版叫 Docker） | 套件中心安装 |
| SSH | 已启用（本文按端口 **25000**） | 控制面板 → 终端机和 SNMP → 启用 SSH |
| 目录 | `/volume1/docker/netease-api` | File Station 创建或 SSH 下 mkdir |

## 1. 方式 A：SSH + docker compose（推荐）

```bash
# 1) 登录 NAS（端口按你实际 SSH 端口）
ssh -p 25000 <你的用户名>@<NAS_IP>

# 2) 建目录并写入 compose 文件
sudo mkdir -p /volume1/docker/netease-api
sudo tee /volume1/docker/netease-api/docker-compose.yml <<'EOF'
services:
  netease-api:
    image: binaryify/netease_cloud_music_api:latest
    container_name: netease-api
    restart: unless-stopped
    ports:
      - "3000:3000"
    healthcheck:
      test: ["CMD-SHELL", "wget -q -O- http://127.0.0.1:3000/ >/dev/null 2>&1 || exit 1"]
      interval: 30s
      timeout: 5s
      retries: 3
EOF

# 3) 启动（DSM 7.2+ 自带 compose v2）
cd /volume1/docker/netease-api
sudo docker compose up -d

# 4) 验证
sudo docker compose ps
curl "http://127.0.0.1:3000/search?keywords=%E6%99%B4%E5%A4%A9&limit=1&type=1"
```

> 老版本 DSM（7.0/7.1）没有 `docker compose` 子命令时，改用
> `sudo docker-compose up -d`（Container Manager 会在项目目录生成同名项目），或直接用方式 B。

## 2. 方式 B：Container Manager 图形界面

1. 把仓库里的 `deploy/netease-api/docker-compose.yml` 下载到电脑；
2. DSM → **Container Manager → 项目 → 新增**；
3. 项目名 `netease-api`，路径选 `/volume1/docker/netease-api`，来源选「上传 docker-compose.yml」，选刚才的文件；
4. 完成 → 等待镜像拉取并启动；「容器」页看到 `netease-api` 运行中（状态「运行良好」即 healthcheck 通过）。

## 3. 防火墙（建议：仅局域网可访问）

控制面板 → 安全性 → 防火墙：

- 规则 1：允许 `局域网网段`（如 192.168.1.0/24）访问 TCP `3000`；
- 默认策略保持「全部拒绝」。
- **不要**在路由器上把 3000 端口映射到公网。

## 4. KaMusic 切换到自建服务

1. 手机与 NAS 同一局域网；
2. App → 设置 → 网络 → **网易云服务地址**；
3. 填 `http://<NAS_IP>:3000`（例：`http://192.168.1.50:3000`）；
4. 保存并**重启 App** 生效；恢复默认即回到 `wyy.music.api.hoilai.cn`。

验证：切网易云音源搜索任意歌曲能出结果并播放，即走通自建链路。

## 5. 日常运维

```bash
# 看日志
sudo docker logs -f --tail 100 netease-api

# 更新镜像
cd /volume1/docker/netease-api
sudo docker compose pull && sudo docker compose up -d

# 停止 / 卸载
sudo docker compose down          # 停止并删容器（数据无状态，随时可重建）
```

## 6. 常见问题

| 现象 | 处理 |
|---|---|
| 拉取镜像超时 | Container Manager → 注册表换源重试；或本地 `docker pull` 后 `docker save/load` 导入 |
| healthcheck 一直 unhealthy | 容器内无 wget 的旧镜像：删掉 compose 里的 `healthcheck` 段再 `up -d`，不影响功能 |
| 手机切过去搜索无结果 | 确认手机与 NAS 同网段；浏览器先开 `http://<NAS_IP>:3000/` 能否访问；再查 App 地址是否漏了 `:3000` |
| 公网想用 | 自行加反向代理 + HTTPS（如 DSM 自带反向代理或 nginx），并在防火墙放行；仍建议仅限自用 |
| 磁盘占用 | 本服务无持久化数据，容器内无状态，无需挂载卷；镜像约 100–200MB |

## 7. 注意

- 仅供个人自用；请遵守网易云相关服务条款，不对外提供服务。
- 免登录解析一般 128k；部分曲目可用性取决于上游策略，与部署无关。

---
*配套文件：`docker-compose.yml`（本目录）· 使用说明：`README.md` · App 端接口契约：`docs/api.md`*
