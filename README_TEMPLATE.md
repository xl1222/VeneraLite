# README 编写模板

> 基于 VeneraNext README 的结构整理，适用于中文开源项目

---

## 1. 顶部头信息（居中对齐）

```markdown
<div align="center">
  <strong>简体中文</strong> | <a href="README.en.md">English</a>
  <br>
  <br>
  <img src="assets/logo.png" alt="项目名" width="200" />

  # 项目名

  [![技术栈 Badge](https://img.shields.io/badge/Flutter-3.41.4-02569B?logo=flutter&logoColor=white&style=flat-square)](技术栈链接)
  [![Release](https://img.shields.io/github/v/release/用户名/项目名?label=Release&color=10B981&style=flat-square)](Release 链接)
  ![License](https://img.shields.io/badge/License-GPL--3.0-10B981?style=flat-square)
  <br>
  [![Downloads](https://img.shields.io/github/downloads/用户名/项目名/total?style=flat-square&color=2ea44f&logo=github)](下载统计链接)
  [![赞助](https://img.shields.io/badge/爱发电-支持我-ff69b4?style=flat-square&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0id2hpdGUiPjxwYXRoIGQ9Ik0xMiAyMS4zNWwtMS40NS0xLjMyQzUuNCAxNS4zNiAyIDEyLjI4IDIgOC41IDIgNS40MiA0LjQyIDMgNy41IDNjMS43NCAwIDMuNDEuODEgNC41IDIuMDlDMTMuMDkgMy44MSAxNC43NiAzIDE2LjUgMyAxOS41OCAzIDIyIDUuNDIgMjIgOC41YzAgMy43OC0zLjQgNi44Ni04LjU1IDExLjU0TDEyIDIxLjM1eiIvPjwvc3ZnPg==)](赞助链接)

</div>
```

**要点**：
- `div align="center"` 居中所有元素
- Logo 宽 200px，位置在标题正上方
- 技术栈 badge 用 `flat-square` 风格，颜色与主题协调
- Release badge 加链接到 Releases 页
- 赞助 badge 用爱发电 logo（base64 SVG）

---

## 2. 目录（自动锚点）

```markdown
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
- [赞助](#赞助)
- [许可](#许可)

---
```

**要点**：
- 章节标题用 `##`，锚点用小写连字符
- 分隔线 `---` 分隔目录和正文
- 链接格式：`[显示文本](#锚点)`

---

## 3. 项目介绍 + 重要提示

```markdown
## 项目介绍

[项目名](GitHub 链接) 是一个基于 [技术栈] 开发的 [一句话描述]，支持 [平台]。

本项目是 [上游项目] 的 fork 分支，定位是 [项目定位]。核心理念是 [核心理念]。

[核心功能一句话说明]。

> [!IMPORTANT]
> **重要声明**：[法律责任声明，例如：本仓库只维护阅读器本体，不提供任何漫画源。请自行合法配置，请不要在本仓库反馈源站内容问题。]

<div align="center">
  <a href="GitHub 链接">
    <img alt="GitHub 主仓库" src="https://img.shields.io/badge/GitHub-主仓库-181717?style=for-the-badge&logo=github&logoColor=white" /></a>
  <a href="镜像链接">
    <img alt="国内镜像" src="https://img.shields.io/badge/Gitee-国内镜像-C71D23?style=for-the-badge&logo=gitee&logoColor=white" /></a>
</div>
```

**要点**：
- 项目链接用 `[项目名](GitHub 链接)`
- 重要提示用 callout 语法：`> [!IMPORTANT]`
- 重要声明内容加粗，语气严肃
- 底部放镜像仓库链接（可选）

---

## 4. 功能亮点（分子章节）

```markdown
## 功能亮点

### 本分支特色

- **功能名称**：简短描述。详细说明使用场景和优势。
- **另一个功能**：描述。补充细节。
- **带技术细节的功能**：说明实现方式。

### 漫画来源

- **本地漫画**：支持格式，适用场景。
- **网络漫画源**：兼容什么 API，能做什么。
- **WebDAV 漫画库**：用途，适合什么服务端。
- **下载内容**：什么时候用。

### 管理与同步

- 管理功能列表。
- 导入/导出/扫描恢复等功能。
- WebDAV 详见 [使用说明](#webdav-详细章节)。

### 跨平台

- 平台列表。
- 构建产物说明。
- 特殊平台分发说明（如 winget）。

完整变更记录见 [CHANGELOG.md](CHANGELOG.md)。
```

**要点**：
- 分子章节用 `###`
- 每个功能用 `- **加粗标题**：描述`
- 内部链接用 `[文本](#锚点)`
- 提供跳转到详细文档的链接

---

## 5. 下载安装（按平台分节 + 表格）

```markdown
## 下载安装

### Android

从 [Releases](GitHub Releases 链接) 下载 APK 安装包：

| 文件名 | 说明 | 适用场景 |
|---|---|---|
| `项目名-xxx-android.apk` | 通用版 | 适用于大多数 Android 设备 |
| `项目名-xxx-android-arm64-v8a.apk` | ARM64 版 | 适用 4GB 以上内存的 64 位设备 |
| `项目名-xxx-android-armeabi-v7a.apk` | ARM32 版 | 较老的 32 位设备 |

**推荐**：如果不确定应该下载哪个，选择通用版 `项目名-xxx-android.apk`。

### Windows

推荐通过 winget 安装，后续可以直接使用同一包 ID 升级：

```powershell
winget install --id 用户名.项目名 --exact
winget upgrade --id 用户名.项目名 --exact
```

也可以从 Releases 下载安装包或 zip 便携版。便携版不受 winget 管理。

详细说明见 [文档路径](文档路径)。
```

**要点**：
- 平台分节用 `###`
- 文件说明用 Markdown 表格（三列：文件名/说明/适用场景）
- 代码块用 ```powershell 标注语言
- 推荐项用 **加粗**
- 提供详细文档的链接

---

## 6. 快速上手（编号列表）

```markdown
## 快速上手

1. 从 [Releases](GitHub Releases 链接) 下载适合当前平台的安装包。
2. 先选择漫画来源：
   - 已经有图片目录、压缩包、PDF 或图片型 EPUB：进入 `本地` -> `导入`。
   - 使用网络漫画源：进入漫画源管理，添加兼容扩展。
   - 使用 NAS/WebDAV 在线阅读：进入 `设置` -> `应用` -> `WebDAV Comic Library` 配置远端目录。
3. 在 `设置` -> `阅读器` 中选择阅读模式。长篇作品推荐瀑布流。
4. 打开漫画详情页，检查章节顺序。用正序/倒序切换调整。
5. 如果作品包含横向双页图，在纵向连续或瀑布流模式中开启拆分双页。
6. 常看的作品可以加入收藏或追更；网络不稳定时先下载章节再阅读。
7. 多设备使用时再配置 WebDAV。注意：数据同步、归档备份、在线漫画库是三套独立配置。
```

**要点**：
- 编号列表 1. 2. 3.
- 路径用反引号
- 子选项用缩进 + `-`
- 每条控制在 1-2 句话内

---

## 7. 使用说明（多级标题 + 目录树）

```markdown
## 使用说明

### 阅读器模式

- **瀑布流（从上到下）**：本分支重点优化的默认模式。适合长篇连续阅读。
- **画廊模式**：传统分页阅读。左右、上下方向可选。
- **连续模式**：在当前章节内连续滚动，不自动跨章节。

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
- 页面顺序按文件名排序。推荐使用 `001.jpg`、`002.jpg`、`003.jpg` 这类命名。
```

**要点**：
- 多级标题展开细节（### ####）
- 目录树用纯文本块，不用语法高亮
- 说明项用缩进 + `-`
- 特殊文件名/变量用反引号

---

## 8. FAQ（问答分两段）

```markdown
## FAQ

### 1. 项目名自带数据源吗？

不自带。项目只提供运行环境，数据需要用户自行合法配置。

### 2. 可以在本仓库反馈数据源问题吗？

不建议，也不会在本仓库处理。与数据源、源站内容、具体作品可用性或版权相关的问题，请不要提交到本仓库。

如果问题能在不涉及具体源站和具体内容的情况下复现，例如阅读器崩溃、界面异常、设置不生效、构建失败，可以提交 issue。
```

**要点**：
- 问题用 `### 1. 标题` 编号
- 回答分两段：简短回答 + 详细说明
- 法律相关语气严肃，明确边界

---

## 9. 开发者入口（文档索引）

```markdown
## 开发者入口

README 面向安装和使用。构建、测试、仓库结构与发布维护说明统一放在开发文档中：

- [构建与开发](doc/development/build.zh.md) / [Build and Development](doc/development/build.en.md)
- [贡献指南](CONTRIBUTING.md) / [Contributing](CONTRIBUTING.en.md)
- [依赖治理](doc/development/dependencies.zh.md)
- [安全政策](SECURITY.md) / [行为准则](CODE_OF_CONDUCT.md)
- [项目结构约定](doc/architecture/project_structure.zh.md)
- [完整文档索引](doc/README.md)
```

**要点**：
- 区分 README 和开发文档
- 中英文双链接
- 用 `-` 列表，清晰层级

---

## 10. 声明（强调法律责任）

```markdown
## 声明

本仓库只维护项目本体，**不提供、内置、托管或推荐任何数据源，也不处理任何源站内容**。

网络读取能力兼容扩展 API，需要用户自行配置合法的扩展；搜索结果、内容可用性和版权均取决于对应源站与扩展实现。

**请不要在本仓库提交与数据源、源站内容、具体作品可用性或版权相关的问题，此类反馈会直接关闭。**
```

**要点**：
- 用粗体强调关键限制
- 明确法律边界
- 语气严肃，不留歧义

---

## 11. 赞助（支持渠道）

```markdown
## 赞助

[![爱发电](https://img.shields.io/badge/爱发电-支持我-ff69b4?style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0id2hpdGUiPjxwYXRoIGQ9Ik0xMiAyMS4zNWwtMS40NS0xLjMyQzUuNCAxNS4zNiAyIDEyLjI4IDIgOC41IDIgNS40MiA0LjQyIDMgNy41IDNjMS43NCAwIDMuNDEuODEgNC41IDIuMDlDMTMuMDkgMy44MSAxNC43NiAzIDE2LjUgMyAxOS41OCAzIDIyIDUuNDIgMjIgOC41YzAgMy43OC0zLjQgNi44Ni04LjU1IDExLjU0TDEyIDIxLjM1eiIvPjwvc3ZnPg==)](爱发电链接)

本项目为个人兴趣维护，不以盈利为目的。如果本项目对你有帮助，欢迎在[爱发电](爱发电链接)上支持作者的持续维护。

赞助状态会通过爱发电 API 定期同步。需要公开鸣谢时，请在订单备注中填写“公开昵称：你的昵称”；未提供公开昵称的订单不会展示。

赞助者名单见 [SPONSORS.md](SPONSORS.md)。
```

**要点**：
- 顶部用爱发电 for-the-badge 风格
- 说明项目性质（非盈利）
- 提供赞助者名单链接

---

## 12. 许可（简洁明了）

```markdown
## 许可

本项目遵循 GPL-3.0 许可。
```

**要点**：
- 一句话说完
- 必要时提供链接到 LICENSE 文件

---

## 通用格式规范

### Badge 颜色参考
| 用途 | 颜色 | 示例 |
|------|------|------|
| 技术栈 | 品牌色 | Flutter `02569B` |
| Release | 绿色 | `10B981` |
| License | 绿色 | `10B981` |
| Downloads | 绿色 | `2ea44f` |
| 警告 | 红色 | `E24B4A` |

### 内联元素
- **加粗**：关键术语、按钮、文件名
- `反引号`：路径、命令、配置项
- [链接]：所有外部引用
- > [!IMPORTANT]：重要声明
- > [!NOTE]：提示信息

### 代码块
- 指定语言：```powershell / shell / json / text
- 目录树用 ```text（不用高亮）

### 分隔线
- 用 `---` 分隔大章节
- 前后空一行

---

## 检查清单

写完 README 后，逐项检查：

- [ ] 所有外部链接可访问
- [ ] Badge 颜色协调，风格统一
- [ ] 目录锚点正确，可跳转
- [ ] 表格对齐，列宽合理
- [ ] 代码块语言标注正确
- [ ] 重要声明用 callout 且加粗
- [ ] 路径、配置项用反引号
- [ ] 语气符合项目定位（严肃/友好）
- [ ] 无错别字，标点正确
- [ ] 在 GitHub 上预览，排版正常

---

## 应用于 VeneraLite

如果你要更新 VeneraLite 的 README，建议：

1. **保留现有定位**：强调「低端设备裁剪分支」（手表、词典笔）
2. **简化安装说明**：只留 Android（你的目标平台）
3. **突出优势**：低内存优化、圆/方屏适配
4. **法律声明**：同样强调不内置漫画源
5. **赞助链接**：可加可无（个人项目建议加）

我需要帮你重写 VeneraLite 的 README 吗？