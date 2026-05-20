# Paster - 实施计划

## 开发阶段概览

项目分 4 个阶段、共 12 个步骤推进。每个步骤完成后验证通过再进入下一步。

---

## 阶段一：项目骨架（步骤 1-3）

### 步骤 1 — 创建 Xcode 项目
- 新建 macOS App 项目，Interface: SwiftUI，Language: Swift
- 项目名：Paster
- Bundle Identifier：com.paster.app
- Minimum Deployment：macOS 14.0
- 勾选 "Use App Sandbox"

**验证**：项目在 Xcode 中能编译通过（⌘B）

### 步骤 2 — 搭建目录结构
- 创建子目录：`Model/`、`Service/`、`UI/`、`Util/`
- 配置 `Info.plist`（隐藏 Dock 图标：LSUIElement = YES）
- 创建 `Assets.xcassets` 添加 AccentColor（`#7EC8E3`）

**验证**：目录结构符合技术规格文档定义

### 步骤 3 — 实现数据模型 ClipboardItem
- 文件：[Paster/Model/ClipboardItem.swift](Paster/Model/ClipboardItem.swift)
- 实现 `Identifiable, Codable, Equatable`
- 字段：id, contentType, textContent, imageFileName, timestamp, isPinned, sourceApp

**验证**：模型文件编译通过

---

## 阶段二：核心服务（步骤 4-5）

### 步骤 4 — 实现数据存储 DataStore
- 文件：[Paster/Service/DataStore.swift](Paster/Service/DataStore.swift)
- 功能：从 UserDefaults 加载/保存元数据
- 功能：图片文件写入/读取/删除
- 功能：过期清理（根据 retentionPeriod）
- 功能：记录上限 500 条自动裁剪

**验证**：单元测试（新增、删除、清理、上限）

### 步骤 5 — 实现剪贴板监听 ClipboardMonitor
- 文件：[Paster/Service/ClipboardMonitor.swift](Paster/Service/ClipboardMonitor.swift)
- 功能：0.5 秒轮询 NSPasteboard
- 功能：changeCount 变化检测
- 功能：去重（内容 hash 对比）
- 功能：获取来源 App，过滤密码管理器
- 功能：区分文字/图片类型

**验证**：启动监听后复制文字和图片，确认 DataStore 收到新记录

---

## 阶段三：用户界面（步骤 6-9）

### 步骤 6 — 实现菜单栏 MenuBarController
- 文件：[Paster/UI/MenuBarController.swift](Paster/UI/MenuBarController.swift)
- 功能：创建 NSStatusBar 图标
- 功能：左键点击切换 NSPopover
- 功能：Popover 内嵌 SwiftUI ContentView
- 功能：右键菜单（设置、退出）

**验证**：App 运行后菜单栏出现图标，点击可弹出空白面板

### 步骤 7 — 实现卡片和搜索组件
- 文件：[Paster/UI/ClipboardCard.swift](Paster/UI/ClipboardCard.swift) — 单条记录卡片
- 文件：[Paster/UI/SearchBar.swift](Paster/UI/SearchBar.swift) — 搜索框
- ClipboardCard：文字/图片两种渲染模式，图钉按钮，点击回贴
- SearchBar：输入框 + 清空按钮，实时过滤

**验证**：组件在预览中正确渲染

### 步骤 8 — 实现主面板 ContentView
- 文件：[Paster/UI/ContentView.swift](Paster/UI/ContentView.swift)
- 组装 SearchBar + 卡片列表 + 底部状态栏
- 实现搜索过滤逻辑
- 实现置顶排序逻辑
- 实现删除确认

**验证**：面板中显示剪贴板历史，搜索/置顶/删除功能正常

### 步骤 9 — 实现设置窗口 SettingsView
- 文件：[Paster/UI/SettingsView.swift](Paster/UI/SettingsView.swift)
- 保留时长选择（Picker 分段控件）
- 排除 App 列表配置（Toggle 列表 + 自定义添加）
- 开机自启开关

**验证**：设置修改后立即生效

---

## 阶段四：收尾完善（步骤 10-12）

### 步骤 10 — 实现开机自启
- 使用 `SMAppService.mainApp.register()` 注册 Login Item
- 首次启动时询问用户是否开启

**验证**：重启 Mac 后 App 自动运行

### 步骤 11 — 整体联调测试
- 端到端测试所有功能
- 边界情况测试（空历史、大量记录、大图片）
- 性能测试（面板响应时间、内存占用）

**验证**：所有功能按照需求文档通过测试

### 步骤 12 — 打包和发布
- 配置 Release Build 签名
- 导出 .app 包
- 创建 DMG 安装包

**验证**：在干净环境下安装运行正常
