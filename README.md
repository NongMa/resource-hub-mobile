# NongMa Drive (Mobile)

Flutter 移动端（Android / iOS / iPadOS），Liquid Glass 液态玻璃风格，功能与桌面端对齐，剔除平台特异性功能。

## 运行

```bash
flutter pub get
flutter run
```

- **Android**：首次构建需要 Gradle / 原生工具链，推荐 JDK 17–21（本仓库开发机用 `flutter config --jdk-dir` 指向 JDK 18）。包名 `com.nongma.drive`，已声明 `INTERNET` 权限并允许自建 HTTP 服务明文回退（`usesCleartextTraffic`）。
- **iOS / iPadOS**：在 macOS 上执行 `cd ios && pod install` 后用 Xcode 打开 `Runner.xcworkspace` 运行。`ios/Flutter/ephemeral/Flutter-Generated.xcconfig` 由 `flutter pub get` 在 macOS 上生成；Windows 上不会生成，构建请在 macOS 进行。Bundle id `com.nongma.drive`，最低 iOS 13，已在 `Info.plist` 配置相册写入权限与 ATS 明文回退。

## 功能

- 登录 / 注册 / 忘记密码（会话安全存储）
- 文件列表 / 网格、文件夹、面包屑、搜索（顶部图标展开，默认隐藏）、排序、分页
- 上传（服务端 ticket + 七牛直传，**流式分片**队列并发）、下载队列
- 长按多选、批量下载 / 删除 / 移动
- 系统分享、复制链接、图片预览、系统打开、**保存图片到相册**
- 个人资料：头像裁剪 / 缓存、昵称、修改密码
- 设置：服务地址、并发数、主题、快速上传开关、**缓存管理**
- 底部液态玻璃 TabBar（Impeller 上折射动效），中间「上传」为独立页面（队列 / 重试 / 移除）

## 平台差异

- 无全局快捷键 / 灵动岛悬浮窗：改为应用内「快速上传」FAB
- 下载到应用沙盒目录，图片可存相册
- 更新检查仅显示版本 + 跳转商店，不下载安装包

设计稿见 `DESIGN.md`，界面预览见 `preview/index.html`，SF Symbols SVG 见 `assets/sf_symbols/`。
