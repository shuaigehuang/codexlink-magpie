# CodexLink v1.3.2 发布说明

发布日期：2026-12-12

CodexLink v1.3.2 是一次面向日常使用的完整更新。本次发布同时包含 Windows
电脑端、Android 手机端、Linux 服务器中继、Cloudflare Workers 中继、完整源码
和两套零基础部署文档。

## 本次重点

- 手机端界面重新设计，适配系统导航栏和安全区域，返回键按页面层级返回。
- 手机端首页可以设置“发送时新建项目”，开启后自动在电脑创建项目和会话，
  关闭后继续最近会话。
- 手机端支持选择系统文件，经中继分块上传到电脑并自动带入当前会话。
- 会话读取增加缓存和增量同步，打开会话自动定位最新消息，长会话支持快速回到底部。
- 思考过程和电脑命令实时同步；命令输出默认折叠，避免长输出占满页面。
- 电脑端新增项目会话自动创建、会话队列、手机令牌管理和断线重连。
- 云服务器管理面板支持增删令牌、查看在线设备和连接地址；安装时可交互选择
  管理面板端口与中转端口。
- Cloudflare Workers 与 Linux 服务器两套中继功能保持一致，均附带小白部署指南。

## 下载文件

| 文件 | 用途 |
| --- | --- |
| `CodexLink-Setup-1.3.2.exe` | Windows 10/11 电脑端，可选择安装目录并支持控制面板卸载 |
| `codexlink-mobile.apk` | Android 手机端，versionName `1.3.2`，versionCode `13` |
| `codexlink-relay-linux-amd64.tar.gz` | x86_64 Linux 服务器中继 |
| `codexlink-relay-linux-arm64.tar.gz` | ARM64 Linux 服务器中继 |
| `codexlink-cloudflare-1.3.2.zip` | Cloudflare Workers 一键部署包 |
| `codexlink-source-1.3.2.zip` | 完整项目源码 |
| `INSTALL-ZH.txt` | 四端安装总说明 |
| `cloud-server-deploy-beginner.md` | 腾讯云 Ubuntu 小白部署指南 |
| `cloudflare-deploy-beginner.md` | Cloudflare Workers 小白部署指南 |
| `sbom-core.json` / `sbom-desktop.json` | CycloneDX SBOM |
| `SHA256SUMS-1.3.2.txt` | 全部发布文件的 SHA256 校验值 |

## 升级说明

1. Windows 电脑端直接运行新安装包覆盖安装，原有加密配置会保留。
2. Android 手机端可直接覆盖安装旧版本；升级后版本应显示 `1.3.2`。
3. Linux 服务器中继按 `GUIDE-ZH.md` 重新解压并执行 `install.sh`，升级前保留
   `/etc/codexlink` 和现有令牌配置。
4. Cloudflare 用户解压新的部署包，保留 `.install-state.json` 和
   `.admin-password`，再次运行 `install.cmd` 即可更新 Worker。

## 安全提示

正式使用请配置 HTTPS/WSS。Cloudflare Workers 会自动提供证书；自有服务器推荐
使用已备案域名和 `--domain` 参数申请证书。明文 HTTP 模式下，电脑令牌、管理密码、
对话内容和 Magpie 密钥都可能被公网中间人截获，仅建议临时测试。

本次 Go 中继和 Windows 电脑端使用 Go 1.27.5 构建，并升级
`golang.org/x/net` 到 0.64.0，已通过 `govulncheck` 扫描。

下载后请使用 `SHA256SUMS-1.3.2.txt` 校验文件完整性。项目不会在 Release 中附带
任何服务器密码、Cloudflare API Token、电脑令牌或管理密码。
