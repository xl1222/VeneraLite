# VeneraLite — 低性能设备适配版

> 本项目基于 [venera-app/venera](https://github.com/venera-app/venera)（上游 v1.6.3）的 Fork，当前版本 **v1.0.0**。
> 原作者因精力有限已停止维护，本 Fork 专注于**智能手表、词典笔等低性能 Android 设备**的适配与性能优化。

[![Flutter](https://img.shields.io/badge/flutter-3.41.4-blue)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/dart-3.8+-blue)](https://dart.dev/)
[![License](https://img.shields.io/badge/license-GPLv3-green)](./LICENSE)
[![Platform](https://img.shields.io/badge/platform-Android-blue)](https://flutter.dev/)
[![GitHub](https://img.shields.io/badge/GitHub-xl1222%2FVeneraLite-blue)](https://github.com/xl1222/VeneraLite)
[![Version](https://img.shields.io/badge/version-v1.0.0-orange)](https://github.com/xl1222/VeneraLite/releases)

一个用 Flutter 编写的 Android 漫画阅读器，支持本地漫画与网络漫画源（通过 JavaScript 扩展），专为低性能终端设备优化。

---

## 本 Fork 做了什么

原始版本面向手机/桌面设备，在 1GB 内存、小屏幕、老 GPU 的设备上会出现布局溢出、卡顿甚至闪退。本 Fork 针对这类设备做了系统性适配，**所有降级策略均通过 `App.isSmallScreen` 判断生效，不影响手机/桌面端的完整体验。**

### 小屏布局适配（201×238dp 级别）
- 新增 `_SmallScreenScaler`（`lib/main.dart`）：检测小屏后，布局先按 360dp 手机宽度计算，再用 `OverflowBox + Transform.scale` 整体缩放显示，**手机版布局不再溢出**，无需为每个页面单独写手表版布局
- 配合原有的 `isSmallScreen` 紧凑布局（漫画网格 brief 模式）

### 老 GPU 渲染回退（Adreno 304）
- 强制回退 **Skia** 渲染器（`AndroidManifest` 中 `io.flutter.embedding.android.EnableImpeller=false`）
- 说明：Flutter 3.41 的 `build` 命令**没有** `--no-enable-impeller` 参数，Manifest 中的 meta-data 是官方唯一的关闭方式

### 内存与性能优化（1GB RAM）
- 图片缓存降至 150 张 / 48MB；磁盘缓存上限 ≤256MB
- 图片解码尺寸上限从 2560×1440 降至 1000×1000
- 关闭毛玻璃（`BackdropFilter`）、阴影与着色（`shadowColor`/`surfaceTintColor` 置透明）
- 列表封面加 `RepaintBoundary` 隔离重绘；阅读器按屏宽解码
- 跳过高刷新率调用；页面转场改用轻量淡入淡出

### 架构级优化
| 优化项 | 文件 | 说明 |
|---|---|---|
| **JS 引擎池降级** | `lib/foundation/js_pool.dart` | 引擎实例数从固定 4 个 isolate 降为小屏 **2 个**。每个 JS 引擎是独立 isolate 与独立内存，漫画源解析全依赖它——这一步直接减半了 JS 引擎的内存占用 |
| **路由转场降级** | `lib/foundation/app_page_route.dart` | 小屏时跳过 PredictiveBack/Slide 转场改用纯 `FadeTransition`。修复了一个缺陷：`ThemeData.pageTransitionsTheme` 会被自定义 `buildTransitions` 覆盖而失效 |
| **阅读器采样降级** | `lib/pages/reader/comic_image.dart`、`images.dart` | `filterQuality` 由 medium 降为 low，并移除阅读器中覆盖降级逻辑的硬编码 `medium` |

---

## 功能特性

- 阅读本地漫画
- 用 JavaScript 编写/扩展漫画源
- 从网络漫画源阅读
- 管理收藏、下载漫画
- 查看评论、标签等信息（源支持时）
- 登录、评论、评分等操作（源支持时）
- 平台：Android（面向低性能设备优化）

## 技术栈

- **Flutter 3.41.4 / Dart 3.8+**
- **Rust**（`rhttp` 网络库，通过 cargokit 接入）
- **QuickJS**（`flutter_qjs`，漫画源 JS 运行时）
- **SQLite3**（本地数据）、**Dio**（HTTP）、**photo_view**（阅读器）

## 从源码构建

前置依赖：Flutter 3.41.4、Rust（含 `armv7-linux-androideabi` 等 Android target）。

```bash
flutter pub get
flutter build apk --release
```

> 本 Fork 仅保留 Android 平台适配（macOS / Linux / Windows / iOS 目录已移除）。

## 项目结构

```
lib/
├── main.dart              # 应用入口、主题、小屏缩放适配
├── init.dart              # 初始化、缓存/内存策略
├── foundation/            # 核心：App 状态、JS 引擎池、图片加载、缓存、路由
│   ├── js_pool.dart       # JS 引擎池（架构优化点）
│   ├── app_page_route.dart# 路由转场（架构优化点）
│   └── image_provider/    # 图片解码与缓存
├── pages/                 # 各页面（含 reader/ 阅读器）
├── components/            # 通用组件
└── network/               # 网络层
```

## 免责声明

- 漫画源为第三方 JS 脚本，其抓取的内容版权归原作者/发布平台所有。
- 请遵守您所在地区的法律法规，勿将本软件用于任何侵犯他人合法权益的用途；如权利人认为相关功能侵犯其权益，请通过 issue 告知，将及时处理。

## 许可证与致谢

- 本项目基于 [venera-app/venera](https://github.com/venera-app/venera)（作者 [@wgh136](https://github.com/wgh136)），沿用其 **GNU General Public License v3.0**，详见 [LICENSE](./LICENSE)。
- 漫画标签中文翻译来自 [EhTagTranslation](https://github.com/EhTagTranslation/Database)。

依据 GPLv3，本 Fork 同样以 GPLv3 开源，任何修改与衍生作品须以相同许可证开放源码。
