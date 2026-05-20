# Paster — 项目指引

## 项目简介

Paster 是一款 macOS 菜单栏历史粘贴板工具。用 Swift + SwiftUI 开发，记录用户复制历史，支持文字和图片，可搜索、置顶、删除，并可设定保留时长。

## 标准文件路径

所有项目标准文件位于 [docs/](docs/) 目录下，开发前**必须先阅读**相关文件：

| 文档 | 路径 | 说明 |
|------|------|------|
| 产品需求 | [docs/requirements.md](docs/requirements.md) | 功能需求、非功能需求、用户故事 |
| 技术规格 | [docs/technical-spec.md](docs/technical-spec.md) | 技术栈、项目结构、数据模型、关键实现 |
| 设计规范 | [docs/design-spec.md](docs/design-spec.md) | 色彩、字体、布局、交互细节 |
| 实施计划 | [docs/implementation-plan.md](docs/implementation-plan.md) | 分阶段实施步骤，每步有验证方式 |

## 开发日志

开发日志位于 [devlog/](devlog/) 目录，按日期命名（`YYYY-MM-DD.md`）。

**每次开发会话结束后**，必须更新当天的开发日志，包括：
- 完成的事项（打勾 ✅）
- 新增的待办事项
- 遇到的阻塞或备注

日志模板参考 [devlog/2026-05-13.md](devlog/2026-05-13.md)。

## 工作规范

### 开发节奏
- 严格按 [docs/implementation-plan.md](docs/implementation-plan.md) 中的步骤顺序执行
- **一次只推进一个步骤**，完成并验证后再进入下一步
- 每步完成后更新开发日志和 todo list

### 代码规范
- 严格遵循 [docs/technical-spec.md](docs/technical-spec.md) 中定义的项目结构和命名
- 所有新文件放在对应的子目录（Model/、Service/、UI/、Util/）
- 不引入任何第三方依赖，全部使用系统原生 API
- 代码不加注释（Swift 代码通过清晰命名自解释），仅在非常规逻辑处加单行注释
- 遵循 Swift 命名惯例：类型用 PascalCase，属性/方法用 camelCase

### UI 实现规范
- 严格遵循 [docs/design-spec.md](docs/design-spec.md) 中的色值、字号、间距
- 使用 SF Symbols 作为图标来源（不引入外部图标库）
- 所有颜色定义为 Asset Catalog 中的 Color Set，便于统一管理

### 质量要求
- 每步完成后进行编译验证（`xcodebuild` 或 Xcode ⌘B）
- 功能完成后对照 [docs/requirements.md](docs/requirements.md) 逐项检查
- 不做过度设计，不实现需求文档中没有的功能

## 项目配置

- Bundle Identifier: `com.paster.app`
- Minimum Deployment: macOS 14.0
- App Sandbox: 启用
- LSUIElement: YES（隐藏 Dock 图标，仅菜单栏）
