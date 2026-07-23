# 微信双开管理器 Skill

一个面向 macOS 智能体的公开 Skill：把用户自己安装的官方微信生成成可独立登录的 `微信2.app`，并完成签名、目录隔离、失败恢复和严格校验。

## 适合什么场景

当用户说“微信双开”“生成微信2”“第二个微信账号”“macOS 多开微信”或需要维护已经生成的微信2时，让智能体使用 `skill/wechat-multi-manager`。

## 安装到智能体

把 `skill/wechat-multi-manager` 目录复制到目标智能体的 skills 目录，并确保保留 `SKILL.md`、`agents/`、`scripts/` 和 `references/`。也可以直接把本仓库路径提供给智能体，例如：

```text
使用 /path/to/wechat-multi-manager-skill/skill/wechat-multi-manager，帮我检查并生成微信2。
```

## 公开边界

本仓库不包含微信程序、微信2 App、账号数据、聊天内容、签名产物或任何密钥。使用者必须自行安装官方微信，并由本人完成扫码登录。

这是 macOS 专用的无沙盒方案：微信2使用本机临时签名，核心 App Sandbox 会被移除。请先阅读 `skill/wechat-multi-manager/references/compatibility.md`，确认自己接受安全和兼容性风险。

## 手动运行脚本

```bash
bash skill/wechat-multi-manager/scripts/inspect_wechat.sh
bash skill/wechat-multi-manager/scripts/create_wechat2.sh --install
bash skill/wechat-multi-manager/scripts/verify_wechat2.sh
open -na "$HOME/Applications/微信2.app"
```

`create_wechat2.sh` 只有显式传入 `--install` 才会写入本机；不要把它用于分发或上传微信副本。

## License

MIT。微信商标、程序和相关知识产权不属于本项目。
