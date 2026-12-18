# svc-core —— 可直接推送到免费 PaaS 的节点模板

基于 `free-dam-man/paas-node-playbook` 的 `deploy/` 补全修正版：
占位符已填、核心版本已验证、多阶段构建能直接跑通。

## 已修正/补全的点

- 固定并验证核心版本 `v26.11.9`（官方 `Xray-linux-64.zip`，内含 `xray` / `geoip.dat` / `geosite.dat`）；
- 原模板 `unzip` 出来的可执行文件叫 `xray`，但 Dockerfile 找 `/out/core` —— 已加 `mv /out/xray /out/core`；
- Alpine 固定到 3.20；`envsubst` 只替换 `UUID`/`WSPATH`/`PORT`，避免误伤模板；
- 附带纯 Python 验活脚本（手机没有 curl 也能跑）和客户端链接生成脚本。
- 加了 nginx 前置：`/` 返回 200（满足 PaaS 健康检查），`${WSPATH}`（默认 `/api`）反代到
  127.0.0.1:9000 的代理核心并透传 WebSocket；公网只暴露 `${PORT}`（默认 8080）一个端口。
- 说明：核心 v26.11.9 启动时会对 WebSocket 传输打一条 deprecated 警告（仍可用），
  PaaS 单端口/HTTP 入口场景下 WS 仍是最省事的组合。

## 文件

| 文件 | 作用 |
|---|---|
| `Dockerfile` | 两阶段构建：拉核心官方二进制 → 最小运行时镜像 |
| `config.template.json` | 节点配置模板（VLESS + WebSocket 单入站） |
| `entrypoint.sh` | 用环境变量渲染配置并启动核心 |
| `nginx.template.conf` | 前置 HTTP：`/` 健康检查 200，`${WSPATH}` 反代核心并透传 WebSocket |
| `tools/verify.py` | 验活：经本地代理 3 次 generate_204 + 出口国家核对 |
| `tools/make_client.py` | 生成 `vless://` 链接或 Clash/Mihomo 节点片段 |

## 部署步骤

1. **生成 UUID**（不写进仓库，只在平台环境变量里填）：
   ```sh
   python3 -c "import uuid; print(uuid.uuid4())"
   ```
2. **推到 GitHub**（仓库名保持中性，如 `svc-core` / `web-service`，别带协议特征词）：
   ```sh
   cd svc-core
   git init
   git add -A
   git commit -m "init"
   git branch -M main
   git remote add origin https://github.com/<USER>/<REPO>.git
   git push -u origin main
   ```
3. **在 PaaS 平台部署**：选 Git 仓库 / Dockerfile 部署，端口跟随平台注入的 `PORT`（默认 8080），环境变量设：
   - `UUID`：必填，第 1 步生成的 UUID
   - `WSPATH`：可选，默认 `/api`
   - `PORT`：一般不用设，平台自动注入
4. **拿到平台分配的域名**后生成客户端配置：
   ```sh
   python3 tools/make_client.py --host <平台域名> --uuid <UUID>
   # Clash/Mihomo 片段：
   python3 tools/make_client.py --host <平台域名> --uuid <UUID> --yaml
   ```
5. **验活**（手机本地有代理客户端时，填它的 HTTP/SOCKS 端口）：
   ```sh
   python3 tools/verify.py --proxy socks5://127.0.0.1:7890 --expected <平台所在国家代码>
   ```
   3/3 返回 204 且出口国家匹配才叫 `RESULT: ALIVE`。

## 端口

- 公网端口：平台注入的 `PORT`（默认 `8080`），由 nginx 监听；
- 内部端口：`127.0.0.1:9000`，只给代理核心用，不对外；
- 健康检查路径：`/`（返回 `200 ok`）。

## 注意事项

- 部署平台前先看它的 ToS/AUP 是否明文禁止代理/隧道用途（见 playbook 的 `SKILL.md`）；
- 遇到绑卡只登记不扣款、试用到期自动转付费无法止损的平台，按 playbook 的分级规则避开；
- 平台可能休眠/到期删除实例，部署当天把生命周期记进台账；
- 本仓库不要提交任何真实 UUID、订阅文件或节点域名。
