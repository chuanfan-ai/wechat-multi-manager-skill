# 兼容性与风险边界

## 当前适用范围

- 目标平台：macOS。
- 原微信：`/Applications/WeChat.app`。
- 目标副本：`~/Applications/微信2.app`。
- 隔离目录：`~/Library/Application Support/微信双开管理器/微信2用户目录`。
- 副本 Bundle ID：`com.chuanfan.wechat2`。

脚本依赖 macOS 自带的 `codesign`、`plutil`、`pgrep`、`ditto`、`dscl` 和 Python 3 标准库。它不安装第三方依赖，也不从网络下载微信。

## 为什么需要无沙盒

部分微信版本会通过 Bundle ID、Crashpad 或 App Sandbox 限制多开。副本使用不同 Bundle ID、独立用户目录和本机临时签名，并移除核心 App Sandbox entitlement 来绕过单实例限制。结果是：

- 副本不再拥有腾讯官方签名；macOS 可能在更新、权限或安全提示上表现不同。
- 副本具备当前用户的普通文件访问权限。只运行可信的本地副本，不把它作为高权限或隔离环境。
- 相机、麦克风、照片等仍受 macOS 权限控制；Skill 不尝试绕过这些权限。
- 微信升级后内部结构可能变化，必须重新检查签名、Bundle ID、版本和环境隔离。

## 公开分享规则

公开仓库只能包含 Skill、脚本、测试和说明。禁止提交：

- `/Applications/WeChat.app` 或任何微信二进制、Framework、App 包和图标资源；
- `~/Applications/微信2.app`；
- `~/Library/Application Support/微信双开管理器/微信2用户目录` 或微信容器数据；
- 任何 Apple ID、GitHub Token、验证码、密码、聊天内容或用户路径日志。

## 失败时的保守处理

签名失败、核心路径不为 `WeChat`、Bundle ID 不匹配、版本记录不一致、微信2仍在运行或出现残留临时项时，停止并报告。不要通过关闭校验、复制账号目录或硬编码另一台机器的路径来“修好”。
