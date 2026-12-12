# CodexLink

[![CI](https://github.com/shuaigehuang/codexlink-magpie/actions/workflows/ci.yml/badge.svg)](https://github.com/shuaigehuang/codexlink-magpie/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

用手机远程连接自己电脑上的 **Codex**，并通过 **Magpie** 管理模型路由和网关密钥。

CodexLink 由三部分组成：Windows 电脑端、Android 手机端，以及部署在自己服务器上的轻量中继。手机不直接暴露电脑端口，所有远程请求都经过中继转发，电脑端负责真正执行。

> **安全提示**：请优先使用已备案域名 + HTTPS。项目保留 HTTP 明文模式用于临时测试，但明文模式下电脑端密钥、对话内容、远程指令和 Magpie 管理结果都可能被公网中间人截获。详见 [安全模型](docs/step-05-security-and-keys.md)。

## 下载 v1.3.4

最新发布页：[CodexLink v1.3.4](https://github.com/shuaigehuang/codexlink-magpie/releases/tag/v1.3.4)

Release 同时提供 Windows 安装包、Android APK、Linux amd64/arm64 中继、
Cloudflare Workers 部署包、完整源码、两套小白教程、SBOM 和 SHA256 校验值。
升级前请阅读 [v1.3.4 发布说明](docs/release-notes-1.3.4.md)。

## 两种部署方案

先选中继方案，再按对应的小白教程一步步做。两种方案功能一致，电脑端和手机端用法完全相同。

| 方案 | 费用 | 适合谁 | 小白教程 |
| --- | --- | --- | --- |
| Cloudflare Workers | 免费（Free 套餐） | 不想买服务器、不想维护 Linux；接受由 Cloudflare 转发 | [Cloudflare Workers 中继：电脑小白部署指南](docs/cloudflare-deploy-beginner.md) |
| 自有 Linux 服务器 | 服务器费用 | 想自己掌控中继和数据；推荐腾讯云 Ubuntu | [云服务器中继：电脑小白部署指南（腾讯云 Ubuntu）](docs/cloud-server-deploy-beginner.md) |

Cloudflare 方案不需要买服务器，部署最快；自有服务器方案不依赖第三方中继，但需要自己维护系统和证书。没有域名时两种方案都能先跑通，但都只建议临时测试。

## 功能

- **远程下达指令**：手机可以在电脑已有会话中继续对话；电脑正在执行任务时，指令会排队并使用同一会话继续，不会另开新会话或中断当前任务。
- **首页自动新建项目**：手机设置中可开启“首页发送时新建项目”。开启后首页指令会在电脑 `D:\codex` 下创建独立项目、建立会话并自动执行；关闭后继续最近会话。新手机默认开启。
- **手机文件上传**：在会话输入框选择系统文件，文件会分块经过中继传到电脑，保存到 `下载\CodexLink`，并可把保存路径带入当前会话继续处理。
- **查看历史会话**：读取电脑上 Codex 的真实会话、轮次、消息和命令记录。
- **实时同步回复与思考**：电脑端生成回复或思考时，手机端约每 0.5 秒增量同步一次；思考完成后自动折叠，无需退出会话再重新进入。
- **Magpie 管理**：查看 Provider、余额、网关密钥，创建/轮换/启停/删除密钥。
- **一次性扫码配对**：电脑端生成 8 位配对码和二维码，10 分钟内有效且只能领取一次。
- **手机令牌管理**：电脑端可查看在线状态、授权时间、到期时间，并单个或全部撤销。
- **服务器管理后台**：在服务器网页中增删电脑端接入令牌、查看在线设备与可用连接地址。
- **自动重连**：电脑端关闭窗口后默认隐藏到系统托盘，保持与中继的连接。
- **标准 Windows 安装包**：可选择安装目录，自动创建开始菜单和桌面快捷方式，并可在 Windows“设置 → 应用”中卸载。
- **统一桌面控制台**：电脑端采用与手机端一致的浅色圆角界面，会话、设备、
  Magpie 和设置页面保持同一套视觉语言。
- **本地密钥保护**：电脑端配置使用 Windows DPAPI 加密；手机令牌保存在系统安全存储。
- **命令输出折叠**：手机端默认折叠长命令输出，只显示可展开的命令摘要。
- **快速回到底部**：长会话新增“回到底部”按钮，打开会话自动定位到最新消息。

## 架构

```mermaid
flowchart LR
    Phone[Android 手机端<br/>Flutter] -->|HTTPS / WSS| Relay[Linux 中继<br/>Go + systemd]
    Desktop[Windows 电脑端<br/>Wails 3] -->|WSS + 电脑端密钥| Relay
    Desktop -->|JSON-RPC / stdio| Codex[Codex app-server]
    Desktop -->|本机 HTTP| Magpie[Magpie 网关]
    Relay -->|转发白名单 RPC| Desktop
```

中继只负责鉴权、配对和请求转发，不保存 Codex 对话内容，也不能主动向电脑下发命令。电脑端始终是执行边界。

## 快速开始

### Cloudflare Workers 免费部署（可选）

不想维护 Linux 服务器时，可以把中继部署到 Cloudflare Workers 免费版：

```bash
export CLOUDFLARE_API_TOKEN="你的 API Token"
cd deploy/cloudflare
node scripts/install.mjs
```

Windows 可以直接双击 `deploy\cloudflare\install.cmd`，按提示粘贴 API Token 和
可选域名，不需要手动设置环境变量。脚本会自动创建 D1、应用迁移、部署 Worker，
并输出管理面板地址。Cloudflare 自动提供 HTTPS/WSS，不产生付费套餐费用。

`workers.dev` 在中国大陆可能被 DNS 污染，建议给 Worker 绑定自己的域名：

```bash
node scripts/install.mjs --custom-domain relay.example.com
```

第一次接触 Cloudflare、或者完全不想敲命令，请直接看：

[Cloudflare Workers 中继：电脑小白部署指南](docs/cloudflare-deploy-beginner.md)

完整说明见 [deploy/cloudflare/README.md](deploy/cloudflare/README.md)。

### 1. 部署中继

准备一台 Linux 服务器和已解析到服务器的域名：

第一次接触 Linux 服务器、或者完全不想查命令，请直接看：

[云服务器中继：电脑小白部署指南（腾讯云 Ubuntu）](docs/cloud-server-deploy-beginner.md)

```bash
tar -xzf codexlink-relay-linux-amd64.tar.gz
cd codexlink-relay-linux-amd64
sudo bash ./install.sh --domain relay.example.com --email you@example.com
```

安装完成后保存终端输出的**中继地址**和**电脑端密钥**。密钥只显示一次。
安装脚本还会生成服务器管理密码，保存在 `/etc/codexlink-relay.env`；打开
安装结束输出的 `管理面板地址` 即可进入管理后台。

在终端中直接运行安装脚本时，脚本会依次询问两个端口：

- **Web 管理面板登录端口**：只用于服务器后台登录、查看在线设备和增删电脑端令牌。
- **电脑/手机中转服务端口**：只用于电脑端和手机端的连接与消息转发。

两个端口必须不同。脚本会自动检查占用、写入防火墙规则，并在最后打印准确的访问地址。
服务器安全组也要分别放行这两个端口。

没有域名时可以临时使用公网 IP：

```bash
sudo bash ./install.sh --http-public YOUR_SERVER_IP
```

该模式使用明文 HTTP/WS，仅建议临时测试。正式使用请改用 `--domain` 启用自动 HTTPS。
默认管理面板端口为 `8080`，例如后台地址是 `http://YOUR_SERVER_IP:8080/admin`。

如果暂时不申请 SSL 证书，但需要同时开放 80 和 443：

```bash
sudo bash ./install.sh --http-dual YOUR_SERVER_IP
```

该模式下 `http://YOUR_SERVER_IP` 和 `http://YOUR_SERVER_IP:443` 都是明文 HTTP，
`443` **不是 HTTPS**。管理密码、电脑端令牌和对话内容都可能被中间人截获，仅适合临时使用。
管理面板默认使用独立端口 `8080`，不会与两个中继端口混用。

### 2. 启动电脑端

1. 运行 `CodexLink-Setup-<版本>.exe`，选择安装目录并完成安装。
2. 安装并启动 Codex 桌面版。
3. 启动 Magpie，确认 `magpie.com` 可在本机运行。
4. 打开 CodexLink，进入“设备配对”，填写中继地址和电脑端密钥。
5. 连接成功后点击“生成配对码”。

卸载时先从系统托盘菜单选择“退出并断开”，再打开 Windows“设置 → 应用 → 已安装的应用”，找到 CodexLink 后点击“卸载”。

电脑端会自动查找 Codex：

```text
%LOCALAPPDATA%\OpenAI\Codex\bin\*\codex.exe
```

仍无法识别时，设置环境变量 `CODEX_CLI_PATH` 指向实际的 `codex.exe`，然后重启 CodexLink。

### 3. 配对手机

1. 安装 `codexlink-mobile.apk`。
2. 打开 App，扫描电脑端二维码；也可以手动填写中继地址和 8 位配对码。
3. 配对成功后即可查看会话、发送指令和管理 Magpie。

手机令牌默认 90 天有效。电脑端“已授权手机”面板可以随时撤销单台或全部手机。

## 下载

构建产物发布在 [GitHub Releases](https://github.com/shuaigehuang/codexlink-magpie/releases)：

| 文件 | 说明 |
| --- | --- |
| `CodexLink-Setup-<版本>.exe` | Windows 10/11 电脑端安装包，可选择安装目录并支持控制面板卸载 |
| `codexlink-mobile.apk` | Android 手机端 |
| `codexlink-relay-linux-amd64.tar.gz` | x86_64 Linux 中继安装包 |
| `codexlink-relay-linux-arm64.tar.gz` | ARM64 Linux 中继安装包 |
| `SHA256SUMS.txt` | 发布文件校验值 |

仓库不提交二进制文件。源码构建方式见下一节。

## 从源码构建

### 环境要求

| 组件 | 版本 |
| --- | --- |
| Go | 1.27+ |
| Node.js | 22+ |
| Flutter | 支持 Dart 3.14+ 的稳定版 |
| Android SDK | API 35+，含 Build Tools 和 CMake |
| Wails 3 | 3.1+ |
| NSIS | 3.13+，构建 Windows 安装包 |
| Linux 中继 | systemd、curl，可选域名和 80/443 端口 |

项目所需的 SDK、构建缓存和签名资料集中放在项目根目录下的 `environment/`。
首次打开新的 PowerShell 终端时，先加载项目环境：

```powershell
. .\environment.ps1
```

Go 模块、Go 构建缓存、Gradle、npm、Flutter Pub、Android SDK 和 JDK
都指向项目内的 `environment/` 与 `.toolchains/`；临时文件放在项目同盘的
`D:\Temp\codexlink`。不会写入 C 盘用户目录。
用户级环境变量也已指向同一位置，因此直接运行 `go`、`npm`、`flutter` 等命令
也会复用 D 盘缓存。只有 Windows 已安装的 CodexLink 程序本身仍在
`C:\Program Files\CodexLink`；需要彻底迁走时，卸载后重新安装并选择 D 盘目录即可。

`deploy/build-package.ps1`、`deploy/build-windows-installer.ps1` 和
`deploy/build-mobile.ps1` 会自动加载该环境。`environment/` 已加入 `.gitignore`，
其中包含签名密钥和部署密钥，不能提交到 Git。

### 电脑端

```powershell
go install github.com/wailsapp/wails/v3/cmd/wails3@latest
cd apps/desktop/CodexLink
wails3 build
```

产物位于 `apps/desktop/CodexLink/bin/`。

生成可选择安装目录、带控制面板卸载功能的 Windows 安装包：

```powershell
pwsh ./deploy/build-windows-installer.ps1
```

安装包输出到 `dist/CodexLink-Setup-<版本>.exe`。构建环境需要 Node.js、Wails 3 和 NSIS 3.x。

正式发布必须使用 Authenticode 证书签名。构建时设置 `CODEXLINK_SIGN_PFX` +
`CODEXLINK_SIGN_PFX_PASSWORD`，或设置证书指纹 `CODEXLINK_SIGN_CERT_SHA1`。发布流水线应同时设置
`CODEXLINK_REQUIRE_SIGNATURE=1`，这样没有可用证书时会直接构建失败，而不是静默产出未签名安装包。

只构建前端：

```powershell
cd apps/desktop/CodexLink/frontend
npm ci
npm run build
```

修改 Go 服务方法后重新生成前端绑定：

```powershell
cd apps/desktop/CodexLink
wails3 task common:generate:bindings
```

### 手机端

```bash
pwsh ./deploy/build-mobile.ps1
```

产物会复制到 `dist/codexlink-mobile.apk`，并生成 SHA256 校验文件。
Release 构建必须配置正式签名（`android/key.properties` 或 `CODEXLINK_ANDROID_*` 环境变量），
未签名时会直接失败。HTTP 明文模式仍可使用，App 会显示未加密风险提示；
正式使用请为中继配置域名和 HTTPS。

### 中继

```powershell
pwsh ./deploy/build-package.ps1 -Arch all
```

脚本在 `dist/` 下生成 amd64/arm64 安装包和 SHA256 校验文件。

## 中继配置

中继通过环境变量配置。`deploy/install.sh` 会自动生成 `/etc/codexlink-relay.env`（权限 `0600`）。

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `CODEXLINK_RELAY_DESKTOP_TOKEN` | 无 | 电脑端密钥，至少 32 字符，必填 |
| `CODEXLINK_RELAY_ADMIN_TOKEN` | 空 | 服务器管理后台密码，至少 32 字符；为空时关闭管理后台 |
| `CODEXLINK_RELAY_PUBLIC_URLS` | 空 | 管理后台展示的公开地址，逗号分隔 |
| `CODEXLINK_RELAY_DATA_DIR` | `./data` | 会话和证书缓存目录 |
| `CODEXLINK_RELAY_LISTEN` | `127.0.0.1:8787` | 电脑/手机中转服务监听地址 |
| `CODEXLINK_RELAY_ADMIN_LISTEN` | 空 | Web 管理面板独立监听地址；为空时兼容旧版，与中转共用端口 |
| `CODEXLINK_RELAY_EXTRA_HTTP_ADDR` | 空 | 额外明文 HTTP 监听地址，例如 `:443` |
| `CODEXLINK_RELAY_PAIR_TTL` | `10m` | 配对码有效期 |
| `CODEXLINK_RELAY_SESSION_TTL` | `2160h` | 手机令牌有效期，默认 90 天 |
| `CODEXLINK_RELAY_TRUST_PROXY` | `false` | 是否信任反向代理写入的 `X-Forwarded-For` / `X-Forwarded-Proto`；仅在本机反向代理会覆盖这些头时启用，否则客户端可伪造 |
| `CODEXLINK_RELAY_ORIGINS` | 空 | 允许的 WebSocket Origin，逗号分隔 |
| `CODEXLINK_RELAY_TLS_DOMAIN` | 空 | 启用自动 HTTPS 的域名 |
| `CODEXLINK_RELAY_TLS_EMAIL` | 空 | Let's Encrypt 通知邮箱 |
| `CODEXLINK_RELAY_HTTP_ADDR` | `:80` | HTTP 跳转/ACME 监听地址 |

安装模式：

```bash
# 自动 HTTPS，推荐
sudo bash ./install.sh --domain relay.example.com --email you@example.com

# 非交互指定两个端口
sudo bash ./install.sh --domain relay.example.com --email you@example.com \
  --relay-port 443 --admin-port 8443

# 公网 IP 明文 HTTP，仅测试
sudo bash ./install.sh --http-public YOUR_SERVER_IP

# 公网 IP 明文 HTTP，并指定两个端口
sudo bash ./install.sh --http-public YOUR_SERVER_IP \
  --relay-port 8787 --admin-port 8080

# 80 和 443 都提供明文 HTTP，不申请 SSL 证书
sudo bash ./install.sh --http-dual YOUR_SERVER_IP

# 只监听 127.0.0.1:8787，交给 Nginx/Caddy 反代
sudo bash ./install.sh --http-only
```

自动化部署可加 `--yes` 跳过询问并使用默认端口。再次运行安装脚本时，默认值会优先沿用
`/etc/codexlink-relay.env` 中已有的两个端口。管理面板端口和中转端口必须不同。

## 服务器管理后台

安装时脚本会生成独立的管理密码。打开：

```text
https://relay.example.com:8443/admin
```
实际地址以安装结束输出为准。管理面板的端口与中转服务端口完全独立；访问中转端口上的
`/admin` 会返回 404，不会暴露登录页。

后台支持：

- 查看中继是否在线、当前在线电脑端和手机数量。
- 查看并复制可用的服务器连接地址，以及每个地址是否加密。
- 生成新的电脑端接入令牌。完整令牌只显示一次，服务器只保存哈希。
- 删除电脑端令牌。删除在线令牌会立即断开对应电脑端，至少保留一个令牌防止失联。

管理后台管理的是**电脑端接入令牌**；手机授权令牌仍由电脑端“已授权手机”面板管理。
管理会话默认 12 小时有效，并带有 CSRF 防护和登录失败限速。

服务管理：

```bash
systemctl status codexlink-relay
journalctl -u codexlink-relay -f
curl https://relay.example.com/healthz
```

## 协议与安全边界

中继暴露以下端点：

| 端点 | 用途 |
| --- | --- |
| `GET /healthz` | 健康检查 |
| `GET /v1/desktop/connect` | 电脑端 WebSocket 长连接 |
| `GET /v1/desktop/sessions` | 列出当前电脑的手机授权 |
| `POST /v1/desktop/sessions/revoke` | 撤销单台或全部手机授权 |
| `POST /v1/pair/claim` | 手机领取一次性配对码 |
| `GET /v1/mobile/connect` | 手机 WebSocket RPC 通道 |
| `POST /v1/mobile/rpc` | 手机 HTTP RPC 通道 |
| `GET /admin` | 服务器管理后台登录页（仅管理面板端口） |
| `POST /admin/login` | 管理员登录（仅管理面板端口） |
| `GET /admin/api/state` | 令牌、在线设备和公开地址状态（仅管理面板端口） |
| `POST /admin/api/tokens` | 生成电脑端令牌（仅管理面板端口） |
| `DELETE /admin/api/tokens/{id}` | 删除电脑端令牌（仅管理面板端口） |

手机只能调用中继白名单中的方法，并按令牌权限分级授权：

| 权限 | 允许的操作 |
| --- | --- |
| `read` | 查看会话、命令记录、Magpie 状态；所有手机令牌都默认包含 |
| `chat` | 在已有会话中发送指令 |
| `files` | 上传文件到电脑 |
| `magpie-admin` | 初始化 Magpie 管理、创建/轮换/启停/删除网关密钥 |

新配对默认只授予 `read`。发送指令、上传文件和 Magpie 管理必须在电脑端配对时显式勾选。
升级后旧的手机令牌会自动降为只读，需要重新配对才能恢复写权限。

手机文件上传按 `4 MB` 分块，单文件最多 `100 MB`。中继只转发分块，不在服务器磁盘持久化文件；电脑端校验分块顺序和完整大小后写入 `下载\CodexLink`。HTTP 明文模式下文件内容同样没有加密保护。

- 中继只持久化手机令牌的 SHA-256 哈希，不保存令牌原文。
- 电脑端令牌只保存 SHA-256 哈希，完整值仅在创建时显示一次。
- 每个电脑端令牌首次连接时会绑定一台电脑设备；其他设备使用同一令牌会收到 `403 device_mismatch`。管理后台可查看绑定设备并解除绑定。
- 更换 `CODEXLINK_RELAY_DESKTOP_TOKEN` 后，中继会自动替换安装令牌并清除旧绑定，旧密钥立即失效。
- 电脑端密钥只保存在电脑本地，使用 Windows DPAPI 加密。
- 手机令牌只保存在 Android 安全存储。
- Magpie Provider Key 和网关密钥不会写入日志；完整密钥只在创建或轮换时返回一次。
- 中继只允许访问本机回环地址或本机网卡地址的 Magpie 管理 API，并禁用 HTTP 代理和重定向，避免管理密钥被转发到外部主机。
- 域名 HTTPS 模式下，80 端口只处理 ACME 验证和 308 跳转到 HTTPS，不会回落到明文 RPC；HTTPS 响应带 HSTS。
- `/healthz` 只返回健康状态，不暴露在线设备数量。
- HTTP 模式不具备机密性和完整性保护，请勿在公共 Wi-Fi 下使用。
- `--http-dual` 的 443 端口仍是 HTTP 明文，不是 HTTPS；不要因为端口号是 443 就认为连接已加密。

漏洞报告方式见 [SECURITY.md](SECURITY.md)。请不要在公开 Issue 中粘贴密钥、令牌、服务器地址或完整日志。

## 目录结构

```text
apps/desktop/CodexLink   Wails 3 电脑端
apps/mobile              Flutter Android 手机端
internal/codex           Codex app-server 客户端
internal/magpie          Magpie CLI / 管理 API 客户端
internal/relay           中继协议、会话存储和 HTTP/WS 服务
internal/dpapi           Windows DPAPI 封装
cmd/codexlink-relay      中继入口
cmd/codexlink-probe      本机只读探测工具
deploy                   Linux 安装包与 systemd 部署
docs                     设计与安全说明
tools                    开发和协议探测工具
```

## 常见问题

### 电脑端显示 Codex 不可用

确认 Codex 桌面版已经启动，并检查“设置”页显示的实际路径。也可以设置 `CODEX_CLI_PATH` 后重启 CodexLink。

### 手机一直显示连接中

依次检查：

1. 电脑端“设备配对”页是否显示中继已连接。
2. 手机填写的中继地址是否与电脑端完全一致。
3. 服务器安全组是否放行安装时选择的管理面板端口和中转服务端口。
4. HTTPS 证书是否有效；HTTP 模式是否被网络环境拦截。
5. 中继日志：`journalctl -u codexlink-relay -f`。

### 手机发送指令提示“已有写入者”

Codex 同一会话只允许一个写入者。电脑端正在回复该会话时，手机会自动重试，不会新建会话。等待电脑完成当前回复，或在电脑上切换到其他会话后重试。

### 关闭电脑端窗口后手机断开

在“设置”中开启“关闭窗口后继续后台运行”。彻底退出请使用系统托盘菜单中的“退出并断开”。

## 开发与测试

```bash
go test ./... -count=1
go vet ./...
cd apps/desktop/CodexLink && go test ./... -count=1 && go vet ./...
cd apps/desktop/CodexLink/frontend && npm ci && npm run build
cd apps/mobile && flutter analyze && flutter test

go install golang.org/x/vuln/cmd/govulncheck@v1.9.0
govulncheck ./...
(cd apps/desktop/CodexLink && govulncheck ./...)

go run ./tools/sbom -dir . -output dist/sbom-core.json -name codexlink
```

CI 会执行相同的构建、测试、`govulncheck`、密钥扫描（gitleaks）并生成 CycloneDX SBOM。
协议验证记录见 `docs/step-01` 至 `docs/step-06`。

## 贡献

欢迎提交 Issue 和 Pull Request。开始前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md) 和 [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)。

## 许可证

[MIT](LICENSE)

CodexLink 与 OpenAI、Codex、Magpie 项目没有官方隶属关系。使用本项目产生的费用、数据和安全风险由使用者自行承担。
