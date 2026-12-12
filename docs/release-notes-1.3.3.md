# CodexLink v1.3.3 发布说明

发布日期：2026-12-12

CodexLink v1.3.3 统一了电脑端与手机端的视觉语言，并重新构建完整四端产物。
本次发布同时包含 Windows 电脑端、Android 手机端、Linux 服务器中继、
Cloudflare Workers 中继、完整源码和两套零基础部署文档。

## 本次重点

- 电脑端总览、会话、Magpie、设备配对、运行日志和设置页面采用全新的浅色界面。
- 桌面控制台使用与手机端一致的浅灰画布、白色圆角卡片、柔和状态色、
  深色主按钮、胶囊输入框和线稿机器人插画。
- 电脑端保留原有全部功能：历史会话、同会话继续发送、命令与思考过程展示、
  Magpie 密钥管理、一次性扫码配对、手机令牌撤销和自动重连。
- Android、Windows、Linux 中继和 Cloudflare 中继版本号统一为 `1.3.3`。

## 下载文件

| 文件 | 用途 |
| --- | --- |
| `CodexLink-Setup-1.3.3.exe` | Windows 10/11 电脑端，可选择安装目录并支持控制面板卸载 |
| `codexlink-mobile.apk` | Android 手机端，versionName `1.3.3`，versionCode `14` |
| `codexlink-relay-linux-amd64.tar.gz` | x86_64 Linux 服务器中继 |
| `codexlink-relay-linux-arm64.tar.gz` | ARM64 Linux 服务器中继 |
| `codexlink-cloudflare-1.3.3.zip` | Cloudflare Workers 一键部署包 |
| `codexlink-source-1.3.3.zip` | 完整项目源码 |
| `INSTALL-ZH.txt` | 四端安装总说明 |
| `cloud-server-deploy-beginner.md` | 腾讯云 Ubuntu 小白部署指南 |
| `cloudflare-deploy-beginner.md` | Cloudflare Workers 小白部署指南 |
| `sbom-core.json` / `sbom-desktop.json` | CycloneDX SBOM |
| `SHA256SUMS-1.3.3.txt` | 全部发布文件的 SHA256 校验值 |

## 升级说明

1. Windows 电脑端直接运行新安装包覆盖安装，原有加密配置会保留。
2. Android 手机端可直接覆盖安装旧版本；升级后版本应显示 `1.3.3`。
3. Linux 服务器中继按 `GUIDE-ZH.md` 重新解压并执行 `install.sh`，升级前保留
   `/etc/codexlink` 和现有令牌配置。
4. Cloudflare 用户解压新的部署包，保留 `.install-state.json` 和
   `.admin-password`，再次运行 `install.cmd` 即可更新 Worker。

## 安全提示

正式使用请配置 HTTPS/WSS。Cloudflare Workers 会自动提供证书；自有服务器推荐
使用已备案域名和 `--domain` 参数申请证书。明文 HTTP 模式下，电脑令牌、管理密码、
对话内容和 Magpie 密钥都可能被公网中间人截获，仅建议临时测试。

下载后请使用 `SHA256SUMS-1.3.3.txt` 校验文件完整性。项目不会在 Release 中附带
任何服务器密码、Cloudflare API Token、电脑令牌或管理密码。
