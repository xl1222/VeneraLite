<div align="center">
  <strong>简体中文</strong>
  <br>
  <br>
  <img src="assets/app_icon.png" alt="VeneraLite" width="200" />

  # VeneraLite

  [![Flutter](https://img.shields.io/badge/Flutter-3.41.4-02569B?logo=flutter&logoColor=white&style=flat-square)](https://flutter.dev/)
  [![Dart](https://img.shields.io/badge/Dart-3.8+-0175C2?logo=dart&logoColor=white&style=flat-square)](https://dart.dev/)
  [![Release](https://img.shields.io/github/v/release/xl1222/VeneraLite?label=Release&color=10B981&style=flat-square)](https://github.com/xl1222/VeneraLite/releases)
  ![License](https://img.shields.io/badge/License-GPL--3.0-10B981?style=flat-square)
  <br>
  [![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white&style=flat-square)](https://flutter.dev/)
  [![GitHub](https://img.shields.io/badge/GitHub-xl1222%2FVeneraLite-181717?style=flat-square&logo=github&logoColor=white)](https://github.com/xl1222/VeneraLite)

</div>

---

## 目录

- [项目介绍](#项目介绍)
- [功能亮点](#功能亮点)
- [下载安装](#下载安装)
- [快速上手](#快速上手)
- [使用说明](#使用说明)
- [FAQ](#faq)
- [开发者入口](#开发者入口)
- [声明](#声明)
- [许可](#许可)

---

## 项目介绍

[VeneraLite](https://github.com/xl1222/VeneraLite) 是基于 [Venera](https://github.com/venera-app/venera) 的 fork 分支，专为**低性能终端设备**（智能手表、词典笔等）优化的 Android 漫画阅读器，支持本地漫画和网络漫画源（通过 JavaScript 扩展）。

本项目从 Venera v1.6.3 分支，上游原作者因精力有限已停止维护。本 fork 定位是面向**1GB 内存、小屏幕、老 GPU 设备**的性能优化分支，核心理念是通过系统级适配策略让这些设备也能流畅运行完整功能的漫画阅读器。

长篇作品可以用瀑布流跨章节连续阅读，也可以把常看的作品收藏、追更、离线下载。所有降级策略均通过 `App.isSmallScreen` 判断生效，不影响手机/桌面端的完整体验。

> [!IMPORTANT]
> **重要声明**：本仓库只维护漫画阅读器本体，不提供、内置、托管或推荐任何漫画源。漫画源需要由用户自行合法配置，请不要在本仓库反馈源站内容、具体作品可用性或漫画源本身的问题。

---

## 功能亮点

### 低端设备适配

- **小屏布局适配（201×238dp 级别）**：新增 `_SmallScreenScaler`（`lib/main.dart`），检测小屏后先按 360dp 手机宽度计算布局，再用 `OverflowBox + Transform.scale` 整体缩放显示，无需为每个页面单独写手表版布局。
- **老 GPU 渲染回退（Adreno 304）**：强制回退 Skia 渲染器（`AndroidManifest` 中 `io.flutter.embedding.android.EnableImpeller=false`）。
- **内存与性能优化（1GB RAM）**：图片缓存降至 150 张 / 48MB；磁盘缓存上限 ≤256MB；图片解码尺寸上限从 2560×1440 降至 1000×1000；关闭毛玻璃、阴影与着色；列表封面加 `RepaintBoundary` 隔离重绘；阅读器按屏宽解码。

### 架构级优化

| 优化项 | 文件 | 说明 |
|---|---|---|
| **JS 引擎池降级** | `lib/foundation/js_pool.dart` | 引擎实例数从固定 4 个 isolate 降为小屏 **2 个**。每个 JS 引擎是独立 isolate 与独立内存，漫画源解析全依赖它——这一步直接减半了 JS 引擎的内存占用 |
| **路由转场降级** | `lib/foundation/app_page_route.dart` | 小屏时跳过 PredictiveBack/Slide 转场改用纯 `FadeTransition`。修复了一个缺陷：`ThemeData.pageTransitionsTheme` 会被自定义 `buildTransitions` 覆盖而失效 |
| **阅读器采样降级** | `lib/pages/reader/comic_image.dart`、`images.dart` | `filterQuality` 由 medium 降为 low，并移除阅读器中覆盖降级逻辑的硬编码 `medium` |

### 漫画来源

- **本地漫画**：适合阅读设备上已有的图片目录、压缩包或图片文档。支持单本目录、批量目录、CBZ、ZIP、7Z、CB7、PDF 和图片型 EPUB 导入。
- **网络漫画源**：兼容 JavaScript 扩展 API。添加扩展后，可使用搜索、分类、排行、探索页、收藏和下载等能力。
- **下载内容**：网络源章节可以下载到本地漫画库，适合移动端离线阅读或网络不稳定时使用。

### 管理功能

- 收藏管理、阅读历史、图片收藏、下载队列和追更。
- 本地漫画导入、导出、扫描恢复、章节删除和存储路径迁移。

---

## 下载安装

### Android

从 [Releases](https://github.com/xl1222/VeneraLite/releases) 下载 APK 安装包：

| 文件名 | 说明 | 适用场景 |
|---|---|---|
| `VeneraLite-xxx.apk` | 通用版 | 适用于大多数 Android 设备 |
| `VeneraLite-xxx-arm64-v8a.apk` | ARM64 版 | 适用 4GB 以上内存的 64 位设备 |
| `VeneraLite-xxx-armeabi-v7a.apk` | ARM32 版 | 较老的 32 位设备 |

**推荐**：如果不确定应该下载哪个，选择通用版 `VeneraLite-xxx.apk`。

---

## 快速上手

1. 从 [Releases](https://github.com/xl1222/VeneraLite/releases) 下载适合当前设备的 APK 安装包。
2. 先选择漫画来源：
   - 已经有图片目录、漫画压缩包、PDF 或图片型 EPUB：进入 `本地` -> `导入`。
   - 使用网络漫画源：进入漫画源管理，添加兼容 JavaScript 扩展 API 的扩展。
3. 在 `设置` -> `阅读器` 中选择阅读模式。长篇作品推荐瀑布流；希望传统翻页时选择画廊；希望只在当前章节内纵向阅读时选择连续模式。
4. 打开漫画详情页，检查章节顺序。如果章节列表方向不符合习惯，用正序/倒序切换调整，应用会记住这个偏好。
5. 常看的作品可以加入收藏或追更；网络不稳定或移动端使用时，可先下载章节再阅读。

---

## 使用说明

### 阅读器模式

- **瀑布流（从上到下）**：默认阅读模式。适合长篇连续阅读，会在接近章节末尾时加载后续章节，阅读体验接近整本连续卷。
- **画廊模式**：传统分页阅读。左右、上下方向可选，适合想严格按页翻看的场景。
- **连续模式**：在当前章节内连续滚动，不自动跨章节。适合希望保留章节边界，但又想纵向浏览的场景。
- **图片预加载**：可在阅读器设置中调整预加载数量。网络较慢时适当增加；移动端内存较小或容易发热时不建议设置过高。
- **进度记录**：阅读器会记录章节、页码和章节组。瀑布流跨章节阅读时也会更新到当前实际章节。

### 本地漫画

- 本地漫画适合阅读设备上已有的作品，也适合管理从网络源下载的章节。
- 支持两类目录结构：

漫画目录/
├── cover.jpg
├── 001.jpg
└── 002.jpg

漫画目录/
├── cover.jpg
├── 第01卷/
│   ├── 001.jpg
│   └── 002.jpg
└── 第02卷/
    ├── 001.jpg
    └── 002.jpg

- `cover.jpg` 可选；如果没有封面，应用会尽量使用第一张图片作为封面。
- 页面顺序按文件名排序。推荐使用 `001.jpg`、`002.jpg`、`003.jpg` 这类命名，避免 `1.jpg`、`10.jpg`、`2.jpg` 在不同工具中排序不一致。
- 批量导入目录时，应选择“包含多本漫画目录”的父目录，而不是某一本漫画内部的章节目录。

### CBZ/ZIP/7Z 导入导出

- CBZ/ZIP/7Z/CB7 适合作为导入、导出、备份、迁移和分发格式。
- 压缩包可以直接包含图片，也可以包含一个顶层目录；如果顶层目录下是章节目录，应用会按章节导入。
- 支持这种打包风格：

猫之眼[北条司].cbz
└── 猫之眼[北条司]/
    ├── cover.jpg
    ├── 第01卷/
    │   ├── 001.jpg
    │   └── 002.jpg
    └── 第02卷/
        ├── 001.jpg
        └── 002.jpg

- 如果压缩包很大，导入需要先解压和复制到本地漫画库，因此更适合“下载后阅读”或“分发迁移”，不适合作为在线流式阅读格式。
- 已导入的本地漫画可以导出为 CBZ，便于备份或在设备之间移动。

### PDF 与图片型 EPUB 导入

- PDF 会在导入时逐页渲染为本地 JPEG 图片，第一页作为封面；导入结果为无章节漫画。
- 图片型 EPUB 会按 spine 顺序提取栅格图片，并尽量保留标题、作者、封面和有效章节导航；原图不会重新压缩。
- 文字型 EPUB、直接绘制的 SVG 页面、加密 PDF，以及 MOBI/AZW/AZW3 暂不支持。
- PDF/EPUB 导入后会占用额外本地存储，阅读器读取的是转换后的图片，不会继续依赖原文件。

### 网络漫画源

- 漫画源通过兼容 JavaScript 扩展 API 的扩展提供。添加扩展后，应用才能搜索、浏览和读取对应站点内容。
- 本仓库不提供源列表，也不处理源站内容问题。搜索不到、章节为空、图片加载失败，通常需要检查对应扩展、源站状态、网络环境或代理设置。
- 不同漫画源提供的能力不同。分类、排行、评论、评分、归档下载、登录等入口会按扩展实际支持情况显示。
- 如果某个源要求登录、Cookie 或站点验证，应在对应源的设置或登录入口中处理。

### 收藏、追更和下载

- 收藏用于长期管理作品，阅读历史用于快速回到最近看过的位置。
- 追更会检查已追更漫画的更新情况，适合连载作品；追更结果依赖对应网络源或收藏数据。
- 下载管理用于离线阅读，网络状况不稳定或移动端使用时尤其有用。下载后的章节会作为本地漫画内容读取。
- 图片收藏和图库浏览适合单独保存、查看喜欢的图片页。
- 本地收藏和网络收藏是不同概念：本地收藏由应用维护，网络收藏依赖对应源站账号和扩展能力。

---

## FAQ

### 1. VeneraLite 自带漫画源吗？

不自带。VeneraLite 只提供阅读器、兼容 JavaScript 扩展 API 的漫画源运行环境和本地管理能力，网络内容需要用户自行合法配置漫画源扩展。

### 2. 可以在本仓库反馈漫画源问题吗？

不建议，也不会在本仓库处理。与漫画源、源站内容、具体作品可用性、章节缺失、图片加载失败或版权相关的问题，请不要提交到本仓库。

本仓库只维护阅读器本体。如果问题能在不涉及具体源站和具体内容的情况下复现，例如阅读器崩溃、界面异常、设置不生效、构建失败，可以提交 issue。

### 3. 为什么搜索不到漫画或图片加载失败？

通常与漫画源扩展、源站状态、网络环境或代理设置有关。请先检查对应漫画源是否仍可用，以及当前设备是否能正常访问对应站点。

### 4. VeneraLite 支持哪些平台？

目前仅支持 Android 平台，专为低性能设备（智能手表、词典笔等）优化。macOS / Linux / Windows / iOS 目录已移除。

---

## 开发者入口

README 面向安装和使用。构建、测试、仓库结构说明如下：

### 从源码构建

前置依赖：Flutter 3.41.4、Rust（含 `armv7-linux-androideabi` 等 Android target）。

```bash
flutter pub get
flutter build apk --release
```

> **签名**：未提供签名配置时会自动回退 Android 默认 debug 签名，开箱即可构建。正式发布请在 `android/key.properties` 中配置自己的 keystore（`storeFile` / `storePassword` / `keyAlias` / `keyPassword`），该文件已在 `.gitignore` 中，不会入库。

### 技术栈

- **Flutter 3.41.4 / Dart 3.8+**
- **Rust**（`rhttp` 网络库，通过 cargokit 接入）
- **QuickJS**（`flutter_qjs`，漫画源 JS 运行时）
- **SQLite3**（本地数据）、**Dio**（HTTP）、**photo_view**（阅读器）

### 项目结构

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

---

## 声明

本仓库只维护 VeneraLite 漫画阅读器本体，**不提供、内置、托管或推荐任何漫画源，也不处理任何源站内容**。

网络阅读能力兼容 JavaScript 扩展 API，需要用户自行配置合法的漫画源扩展；搜索结果、章节加载、图片可用性和内容版权均取决于对应源站与扩展实现。

**请不要在本仓库提交与漫画源、源站内容、具体作品可用性或版权相关的问题，此类反馈会直接关闭。**

---

## 许可

本项目基于 [venera-app/venera](https://github.com/venera-app/venera)（作者 [@wgh136](https://github.com/wgh136)），沿用其 **GNU General Public License v3.0**，详见 [LICENSE](./LICENSE)。漫画标签中文翻译来自 [EhTagTranslation](https://github.com/EhTagTranslation/Database)。

依据 GPLv3，本 Fork 同样以 GPLv3 开源，任何修改与衍生作品须以相同许可证开放源码。