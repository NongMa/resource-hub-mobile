# NongMa Drive 移动端

基于 [Flutter](https://flutter.dev) 的网盘移动客户端（Android / iOS / iPadOS），Liquid Glass 液态玻璃风格。应用本身不含服务端：登录、文件、上传、分享等接口全部由另一个项目 [NongMa/resource-hub](https://github.com/NongMa/resource-hub) 提供，需要自行部署该服务并填入自己的访问地址。

## 截图

> 截图为演示环境；账号、邮箱、服务地址、文件名等真实信息均已打码。

| 文件 | 传输中心 | 预览 |
| :---: | :---: | :---: |
| ![文件](docs/screenshots/files.png) | ![传输中心](docs/screenshots/transfer.png) | ![预览](docs/screenshots/preview.png) |

| 我的 | 设置 | 登录 |
| :---: | :---: | :---: |
| ![我的](docs/screenshots/profile.png) | ![设置](docs/screenshots/settings.png) | ![登录](docs/screenshots/login.png) |

## 运行

需要 Flutter 3.38+ / Dart 3.10+。

```bash
flutter pub get
flutter run
```

首次使用在登录页底部的「服务器设置」里填写服务端地址（类似 `https://your-own-deployment.example.com/`），保存后即可登录。地址与登录会话保存在本地（`SharedPreferences` + `flutter_secure_storage`），重启自动恢复。

平台构建说明：

- **Android**：需要 JDK 17–21 与 Android SDK；包名 `com.nongma.drive`，已声明 `INTERNET`、`REQUEST_INSTALL_PACKAGES` 权限，并允许自建 HTTP 服务的明文回退（`usesCleartextTraffic`）。
- **iOS / iPadOS**：在 macOS 上先 `cd ios && pod install`，再用 Xcode 打开 `Runner.xcworkspace`。Bundle id `com.nongma.drive`，最低 iOS 13，已配置相册写入权限与 ATS 明文回退。

## 功能

- 登录 / 注册 / 忘记密码：服务地址校验、图形验证码、邮箱验证码、会话安全存储
- 文件：网格 / 列表双视图（横竖屏均可切换）、文件夹与面包屑、顶部搜索、按上传时间正/倒序、分页（每页 30，滚动自动加载、去重）
- 上传：服务端 ticket + 七牛直传，流式上传队列、并发数可配置、传输中心逐项进度与重试
- 下载：下载队列、仅 Wi-Fi 开关、并发数可配置、保存图片到相册
- 多选：长按进入、批量下载 / 删除 / 移动；搜索激活自动退出多选
- 预览：图片手势缩放、同图模糊铺底、分享 / 复制链接 / 保存到相册 / 用其他应用打开（下载可取消）
- 我的：头像裁剪与缓存、昵称、修改密码（独立二级页）
- 设置：服务地址、上传/下载并发、自动下载网络、外观、默认视图、缓存管理（头像/缩略图/预览/下载）
- 检查更新（Android）：从 GitHub Releases 检测新版本、应用内下载并交给系统安装器；iOS 不提供（无法侧载）
- 界面：液态玻璃底栏与浮层、静态磨砂内容卡片、iOS 式回弹滚动、骨架屏加载、深色模式

## 打包与发布

本地打包：

```bash
flutter build apk --release
```

产物在 `build/app/outputs/flutter-apk/app-release.apk`，使用 debug 签名（`android/app/build.gradle.kts` 的 `release` 指向 `signingConfigs.debug`），适合自用分发；正式上架需要配置自己的签名。

CI 见 [`.github/workflows/android-release.yml`](.github/workflows/android-release.yml)：推送 `master` 且 `pubspec.yaml` 的 `version:` 变化时，自动创建 `v<语义版本>` 标签、构建 release APK 并发布到 GitHub Releases。

应用内「设置 → 关于 → 检查更新」会读取本仓库 (`NongMa/resource-hub-mobile`) 的最新 Release 并对比版本号，因此发版只需要修改 `pubspec.yaml` 的 `version` 后推送即可（`0.1.1+2` → 标签 `v0.1.1`）。

## 相关

- 服务端：[NongMa/resource-hub](https://github.com/NongMa/resource-hub)（Next.js + Supabase/PostgreSQL + 七牛云）
- 桌面端：[NongMa/drive](https://github.com/NongMa/drive)（MyGo 原生 UI）
- 设计稿：`DESIGN.md`；界面预览：`preview/index.html`；SF Symbols 图标：`assets/sf_symbols/`