# Paster - 技术规格文档

## 技术栈

| 层面 | 技术 | 理由 |
|------|------|------|
| 语言 | Swift 5.9+ | macOS 原生开发语言 |
| UI 框架 | SwiftUI | 声明式 UI，开发效率高 |
| 系统 API | AppKit (NSStatusBar, NSPasteboard, NSPopover) | 菜单栏和剪贴板必须用 AppKit |
| 数据存储 | UserDefaults + FileManager | 轻量级，无需引入数据库 |
| 依赖管理 | 无外部依赖 | 全部使用系统原生 API |
| 最低部署 | macOS 14 (Sonoma) | 保证 SwiftUI 新特性可用 |

## 项目结构

```
Paster/
├── Paster.xcodeproj/
│   └── project.pbxproj
├── Paster/
│   ├── PasterApp.swift              # @main 入口
│   ├── Model/
│   │   └── ClipboardItem.swift      # 数据模型定义
│   ├── Service/
│   │   ├── ClipboardMonitor.swift   # 剪贴板监听服务
│   │   └── DataStore.swift          # 数据持久化服务
│   ├── UI/
│   │   ├── MenuBarController.swift  # 菜单栏图标 + Popover
│   │   ├── ContentView.swift        # 主面板根视图
│   │   ├── ClipboardCard.swift      # 单条记录卡片
│   │   ├── SearchBar.swift          # 搜索框组件
│   │   └── SettingsView.swift       # 设置窗口
│   ├── Util/
│   │   └── DateFormatter+Ext.swift  # 日期格式化扩展
│   └── Assets.xcassets/             # 图标和颜色资源
└── docs/                            # 项目文档
```

## 数据模型

```swift
struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    let contentType: ContentType
    var textContent: String?
    var imageFileName: String?       // 图片存在磁盘，这里只存文件名
    let timestamp: Date
    var isPinned: Bool
    var sourceApp: String?           // 来源应用名

    enum ContentType: String, Codable {
        case text
        case image
    }
}
```

### 数据存储方案

- **元数据**：`UserDefaults` 中存 JSON 数组（最多 500 条）
- **图片**：`~/Library/Application Support/Paster/Images/` 目录下存 PNG 文件
- 图片文件名格式：`{uuid}.png`
- 启动时从 UserDefaults 加载，退出时保存
- 每次新增记录时触发过期清理

## 关键实现细节

### 剪贴板监听

```swift
// 使用 Timer 定时轮询 NSPasteboard.general
// 通过 changeCount 判断是否有新内容
// 对比上次的 content hash 做去重
```

- 间隔：0.5 秒
- 去重策略：对比文字内容 / 图片 data 的 hash
- 获取来源 App：`NSWorkspace.shared.frontmostApplication?.localizedName`

### 菜单栏实现

- `NSStatusBar.system.statusItem` 创建菜单栏项
- 图标使用 SF Symbol `clipboard` 或自定义图标
- 左键点击切换 `NSPopover` 的显示/隐藏
- `NSPopover` 内嵌 SwiftUI 视图（通过 `NSHostingView`）

### 隐私过滤

- 维护一个可配置的忽略 App 名称列表
- 在 `ClipboardMonitor` 记录新内容前检查来源 App
- 默认列表：["1Password", "Keychain Access", "Bitwarden", "Dashlane"]

### 过期清理

- 每次新增记录时触发
- 逻辑：`now - item.timestamp > retentionPeriod && !item.isPinned` → 删除
- 同时删除关联的图片文件

### 开机自启

- 使用 `SMAppService.mainApp.register()` (macOS 13+)
- 需在 Xcode 中配置 App Sandbox 和 Login Items

## 安全考量

- 剪贴板数据明文存储在本地，不做加密
- 用户数据仅在本机，不联网
- 不记录来自密码管理器应用的内容
- 使用 App Sandbox（沙盒模式）
