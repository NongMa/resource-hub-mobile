# NongMa Drive 移动端（Flutter）设计方案

## 1. 目标与范围

在仓库根目录下新增 `mobile/` Flutter 工程，构建 **Android + iOS（含 iPadOS 适配）** 应用，视觉采用**液态玻璃（Liquid Glass）**风格，功能与桌面端对齐，剔除平台特异性功能。

- 应用名：NongMa Drive（资源管家）
- 包名：`com.nongma.drive`（与桌面端一致）
- 服务端：**复用现有 Next.js 服务**，不新写后端；用户自行部署并在 App 内配置服务地址
- 私有部署域名不得出现在任何公开文件/源码中，仅用占位地址

---

## 2. 技术选型

| 领域 | 选型 | 理由 |
|---|---|---|
| UI 框架 | Flutter 3.x / Dart 3.x | 跨 iOS/Android/iPadOS 一套代码 |
| 液态玻璃 | `liquid_glass_easy ^5.2.0` | pub.dev 已验证发布者（hexamil.com），提供 `LiquidGlassLens`、`LiquidGlassScaffold`、`LiquidGlassTabBar`、`LiquidGlassBlender`、`LiquidGlassSheet` 等；Impeller（现代 iOS/Android 默认）下直接折射实时背景，Skia 下用 `LiquidGlassView` 兜底或切 lite glass |
| 路由 | `go_router` | 声明式路由、深链、认证守卫 |
| 网络 | `dio` + `cookie_jar` | Cookie 会话（与服务端 NextAuth 一致）、拦截器统一处理错误 |
| 会话存储 | `flutter_secure_storage` | Keychain/Keystore 保存 cookie，替代桌面端明文 session.json |
| 本地设置 | `shared_preferences` | 服务地址、并发数、UI 偏好 |
| 文件选择 | `file_picker` | 图片/视频/文档/任意文件 |
| 图片预览/缓存 | `cached_network_image` + `photo_view` + `flutter_cache_manager` | 缩略图/预览缓存，手势缩放 |
| 头像裁剪 | `image_cropper` | 圆形裁剪，输出 256×256 JPEG |
| 文件打开 | `open_filex` / `url_launcher` | 系统查看器打开 PDF/视频/音频 |
| 下载 | `dio download` + 应用文档目录 | 沙盒内存储，队列并发 |
| 分享 | `share_plus` | 系统分享面板替代桌面端自动打开浏览器 |
| 剪贴板 | `flutter/services` Clipboard | 复制链接 |
| 通知 | `flutter_local_notifications` | 后台上传/下载进度 |
| 上传 | 服务端 ticket + 七牛直传（multipart） | 与桌面端一致 |
| 状态管理 | `Riverpod` 或 `Provider` | 轻量的全局状态（会话、上传队列、选择集） |
| 图标 | iOS：原生 SF Symbols（通过 MethodChannel / `cupertino_icons` 兜底）；Android：Material Symbols Rounded（风格最接近 SF Symbols）；设计稿统一用 SF Symbols 风格 SVG | Apple 的 SF Symbols 为专有资源，不能作为文件打包分发；手机上走原生渲染，风格与原型对齐 |
| 测试 | `flutter_test` + `integration_test` | 关键流程与 UI 测试 |

> 说明：液态玻璃对 GPU 有成本，列表内不放置 lens；只在**悬浮的 chrome**（顶部工具条、底部 TabBar、FAB、弹窗/底部面板）使用玻璃，列表滚动内容保持普通绘制。用 `LiquidGlassBatch`/`LiquidGlassBlender(smoothness: 0)` 合并同组 lens，降低 backdrop 读取次数。

---

## 3. 功能映射（与桌面端对齐，标注移动端处理）

### 3.1 保留（核心功能）
| 功能 | 移动端实现要点 |
|---|---|
| 登录 / 会话恢复 / 退出 | 邮箱+密码；验证码按需展示（SVG）；票据换 cookie；安全存储恢复会话；退出清存储 |
| 注册 | 授权码 + 昵称 + 邮箱 + 邮箱验证码 + 密码/确认；60s 倒计时；成功自动登录 |
| 忘记密码 | 邮箱 + 验证码 + 新密码；成功后回登录 |
| 文件浏览 | 列表 + 网格双视图；文件夹快捷区；面包屑；搜索（`q`）；无限滚动分页（`page/pageSize/hasMore`，优于桌面端固定 100 条） |
| 排序 | 补桌面端缺失的 UI：`sort=asc/desc` 切换 |
| 上传 | ticket → 七牛 multipart → `POST /api/files` 落库；分类筛选；并发队列；应用内上传中心 + 通知；上传到当前目录 |
| 下载 | 签名 URL 下载到应用文档目录；队列 + 并发（1–10 设置项）；进度环/通知；同名 `-1/-2`；图片可存相册 |
| 批量操作 | 长按进入多选；底部操作条（下载/删除/移动到）；全选；删除二次确认；移动目标来自 `AllFolders()` BFS |
| 分享 | `POST /api/share` 拿链接 → `share_plus` 系统分享 + 复制按钮（不自动跳浏览器） |
| 预览 | 图片：应用内手势缩放（用 `previewUrl`）；PDF/视频/音频：`open_filex` 系统查看器 |
| 个人资料 | 头像点击选图 → 圆形裁剪 → 上传 ticket → 七牛 → `PATCH /api/user`；头像缓存（key + updatedAt）；昵称修改；修改密码（旧密码校验） |
| 设置 | 见下方「4. 设置项设计」，含服务地址、并发数、视图偏好、**快捷上传入口开关**、主题、缓存管理、关于/版本 |

### 3.2 剔除（平台特异）
| 桌面功能 | 移动端处理 |
|---|---|
| 灵动岛悬浮窗 / 屏幕热区轮询 / 全局快捷键 | 剔除；改为应用内「快速上传 FAB」+ 系统分享扩展入口（可选），设置里只保留「快捷上传入口开关」 |
| 全局快捷键录制 / `CmdOrCtrl` | 剔除 |
| 下载目录任意路径选择 | 剔除路径输入；固定应用沙盒下载目录 + 图片存相册 |
| 应用内更新检查/下载 exe/dmg 安装 | 剔除；设置里仅显示版本号 + 跳转 App Store / Google Play（可配置商店地址） |
| 拖放文件 / 原生多窗口 WebView / 标题栏拖拽 / 3D 倾斜 | 剔除，改移动适配（触摸、手势、单窗口路由） |
| 明文 `session.json` | 改安全存储 |
| `DiscardAvatar` 桌面端误用 GET | 移动端用 `DELETE /api/user/avatar?key=...` |

### 3.3 iPadOS 适配
- 使用 `LayoutBuilder` / `MediaQuery.sizeOf` 响应宽度：手机单栏；iPad 采用**侧栏（导航）+ 详情**双栏（类似桌面），宽屏显示网格更多列
- 支持分屏（Split View）与舞台管理器（Stage Manager）：最小宽度适配、安全区域、`SafeArea`
- 顶部/底部玻璃 chrome 随尺寸调整；侧栏在窄屏折叠为抽屉
- 支持外接键盘快捷键（可选，非全局）：如 `Ctrl+F` 搜索、`Esc` 退出多选 —— 用 `FocusableActionDetector` + `Intent`，不属于“全局快捷键设置”范畴

---

## 4. 设置项设计

### 入口
- **手机**：底部 TabBar「我的」→ 个人资料页右上角齿轮 ⚙ → 设置；或个人资料页底部「设置」列表项
- **iPad**：左侧栏底部「Settings / 设置」
- 登录后主界面也可从顶部工具条的 ⚙ 直达

### 设置页内容（分组）
| 分组 | 项目 | 说明 |
|---|---|---|
| 连接 | 服务地址 | 可输入自建部署地址（占位示例），保存后重建 ApiClient |
| 传输 | 下载并发数 1–10 | 与桌面端一致，默认 1 |
| 传输 | 上传并发数 1–10 | 替代桌面端硬编码 10，默认 3 |
| 传输 | 自动下载网络 | 仅 Wi-Fi / Wi-Fi + 蜂窝（移动端新增） |
| 界面 | 外观 | 跟随系统 / 浅色 / 深色（对应本原型右上切换） |
| 界面 | 默认视图 | 列表 / 网格 |
| 上传 | 快速上传入口 | 开关：显示/隐藏主页 FAB（替代桌面端灵动岛+快捷键） |
| 存储 | **缓存管理** | 见下 |
| 账号 | 个人资料 / 修改密码 | 跳转对应页面 |
| 关于 | 版本号、检查更新 | 仅显示版本 + 跳转 App Store / Google Play（不下载安装包） |
| 退出 | 退出登录 | 二次确认，清安全存储 + 缓存（可选保留） |

### 缓存管理（新增需求）
缓存来源与清理策略：
- **头像缓存**：`avatar-cache` —— 按 `image key + updatedAt` 命名的本地 JPEG
- **缩略图缓存**：`flutter_cache_manager` 缓存的 `thumbnailUrl` 图片（`imageView2/1/w/400/h/400`）
- **预览缓存**：`previewUrl` / `smallUrl` 的大图缓存
- **已下载文件**：应用文档目录下的下载文件（单独统计，不混入「缓存」）

设置页展示：
- 各类缓存占用大小（KB/MB），实时统计（异步计算，避免阻塞 UI）
- 「清理头像/缩略图/预览缓存」按钮 —— 只删缓存，不动已下载文件
- 「清理全部缓存」按钮 —— 二次确认
- 「清空下载文件」独立入口（二次确认，提示不可恢复）
- 清理后即时刷新显示，并发射事件让图片组件重新加载

实现要点：
```
services/cache_manager.dart
  cacheDirs() -> {avatar, thumbnails, previews, downloads}
  sizeOf(dir) -> Future<int>
  clearAvatar() / clearThumbnails() / clearPreviews() / clearDownloads()
  clearAllCaches()
```
注意：清理缩略图/预览缓存用 `flutter_cache_manager` 的 `emptyCache()` 或按 key 删除；头像缓存按目录清空并重置「头像缓存校验」状态，下次进入个人资料自动重新拉取。

---

## 5. API 客户端设计（Dart）

统一 `ApiClient` 类，持有 `CookieJar` + `Dio`：

```
lib/api/
  api_client.dart        // dio 实例、拦截器、错误处理、baseUrl 管理
  auth_api.dart          // login/register/reset/email-code/captcha/session/csrf/callback
  files_api.dart         // files list/create/patch/delete, folders, share
  upload_api.dart        // upload ticket + qiniu multipart（进度回调）
  user_api.dart          // profile get/patch, avatar ticket/upload/get/discard, password
```

关键请求（与服务端对齐）：
- `GET /api/files?folderId=&q=&page=&pageSize=&sort=` → `{files,total,page,pageSize,hasMore}`
- `POST /api/upload` ticket：`{fileName,folderId}` → `{token,key,uploadUrl}`
- multipart 字段：`token/key/file`（file 字段名为**实际文件名**）
- `POST /api/files` 落库：`{name,key,size,mimeType,folderId}`
- `GET/PATCH /api/user`、`POST /api/user/avatar`、`DELETE /api/user/avatar?key=`、`POST /api/user/password`
- `POST /api/auth/callback/credentials` 用 form-urlencoded：`csrfToken/email/password/loginTicket/callbackUrl/json=true`
- 错误统一解析 `{error, code, message}`，按 code 映射中文文案（与桌面端一致）

---

## 6. 目录结构（拟）

```
mobile/
  pubspec.yaml
  lib/
    main.dart
    app.dart                  // MaterialApp.router + 主题 + 液态玻璃配置
    router.dart               // go_router 路由与 auth guard
    theme/
      glass_theme.dart        // 液态玻璃风格 token、通用 Lens 封装
    api/                      // 见上
    models/                   // FileItem, Folder, Profile, UploadTask, DownloadTask
    providers/                // session, files, uploads, downloads, selection, settings
    screens/
      auth/                   // login, register, forgot_password
      files/                  // files_home（列表/网格/面包屑/搜索/批量条）
      preview/                // image_preview, file_open
      profile/                // profile, avatar_crop
      settings/               // settings
    widgets/
      glass_app_bar.dart
      glass_tab_bar.dart
      glass_action_sheet.dart
      file_card.dart / file_row.dart
      upload_center_sheet.dart
      batch_action_bar.dart
    services/
      upload_service.dart     // 队列、并发、通知
      download_service.dart   // 队列、并发、通知
      avatar_cache.dart
      session_store.dart
  test/
  integration_test/
  assets/
  android/  ios/              // Flutter 生成后配置签名/权限/URLScheme
```

---

## 7. 分阶段实施计划

1. **阶段 1 — 工程与基础设施**：创建 Flutter 工程、依赖、主题与液态玻璃 token、go_router、ApiClient + 会话存储、错误模型
2. **阶段 2 — 认证**：登录/注册/忘记密码 + 会话恢复 + 退出；SVG 验证码；安全存储
3. **阶段 3 — 文件主页**：列表/网格、文件夹、面包屑、搜索、排序、分页、空/错态；iPad 双栏
4. **阶段 4 — 上传/下载**：ticket + 七牛直传、队列并发、通知、上传中心、下载队列、缩略图缓存
5. **阶段 5 — 批量/分享/预览**：长按多选、批量操作、系统分享、图片预览与系统打开
6. **阶段 6 — 个人资料/设置**：头像裁剪+缓存、昵称、修改密码、设置项、商店跳转
7. **阶段 7 — 打磨与测试**：液态玻璃性能与降级（lite glass）、iPadOS 分屏、深色模式、无障碍、单测/集成测试、README

---

## 8. 需要与用户确认的开放问题

1. 是否使用 `liquid_glass_easy`（推荐），还是纯 `BackdropFilter` 自研？
2. 商店地址 / bundle id / 签名配置由谁提供？服务端地址是否允许 App 内输入（同桌面端）？
3. 阶段 4 的后台上传/下载是否首发就做通知，还是先做应用内进度？
4. 是否需要 iOS Share Extension / Android ACTION_SEND 外部入口（系统分享面板把文件送进 App 上传）？这会显著增加原生侧工作量，建议二期。
