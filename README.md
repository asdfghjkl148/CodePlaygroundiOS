# 代码游乐场 CodePlayground（iOS）

一个运行在 iPhone / iPad 上的编程实验软件，SwiftUI + WKWebView 架构：

- **5 种语言切换**：Python、C++、Java、JavaScript、C#（顶部彩色芯片，切换时各自保留代码）
- **图形化界面**：深色编辑器、CodeMirror 语法高亮、行号、自动闭合括号、括号匹配、当前行高亮
- **交互式运行**：
  - Python / C++ / Java / C#：调用 Judge0 公共在线编译服务（`ce.judge0.com`），输出显示在底部面板，支持填写标准输入 stdin
  - JavaScript：在 App 内的 WKWebView 网页引擎里本地运行，带控制台输出面板，无需联网
- **JavaScript 网页预览 + 导出 HTML**：点「运行」或「预览」打开全屏网页预览；菜单里可导出完整可独立打开的 `.html`
- **打开文件 / 导出文件**：通过系统文件选择器打开 `.py .cpp .cc .cxx .h .java .js .mjs .cs .txt` 等源码文件（自动识别语言），打开 `.html` 直接网页预览；可把当前代码导出成对应扩展名的源码文件

## 目录结构

```
CodePlaygroundiOS/
├── .github/workflows/build.yml          # GitHub Actions：云端 Mac 打包未签名 IPA
├── exportOptions.plist
├── CodePlayground.xcodeproj/
└── CodePlayground/
    ├── App.swift                        # App 入口
    ├── ContentView.swift                # 主界面（标题栏、语言芯片、编辑器、输出面板、操作栏）
    ├── Languages.swift                  # 5 种语言配置与示例代码
    ├── WebView.swift                    # WKWebView 编辑器 + 原生/JS 桥接
    ├── Runner.swift                     # Judge0 在线运行 + JS 网页预览 HTML 生成
    ├── PreviewView.swift                # 全屏网页预览（可刷新、导出 HTML）
    ├── FileSupport.swift                # 文件打开/导出文档类型
    ├── Info.plist
    ├── Assets.xcassets/
    └── www/
        ├── editor.html                  # 代码编辑器页面
        ├── editor.css                   # 编辑器主题
        ├── editor.js                    # CodeMirror 初始化与桥接
        └── lib/                         # 本地 CodeMirror 5.65.18（离线可用）
```

## 云端打包未签名 IPA

推送到 `main` 后 GitHub Actions 自动运行「构建未签名 IPA」（也可在 Actions 页面手动 Run workflow）：

1. 打开仓库 **Actions** → 最新运行 → 底部 **Artifacts** 下载 `CodePlayground-unsigned-IPA`
2. 解压得到 `CodePlayground-unsigned.ipa`
3. Windows 上用 Sideloadly 打开 IPA，填 Apple ID 签名后安装到 iPhone

无需 Mac、无需 Apple 开发者账号、无需任何证书或 Secrets。

## 运行说明

- Python / C++ / Java / C# 的在线运行依赖网络，使用的是 Judge0 免费公共接口，请求过多可能被限流；若提示连接失败，检查网络后重试。
- Java 示例的公共类名必须为 `Main`（Judge0 的入口类约定）。
- JavaScript 完全离线运行；如果写的是完整 HTML（以 `<!DOCTYPE` / `<html` 开头或包含 `<body>`），预览和导出的就是原 HTML，否则会包装成带底部控制台面板的完整页面。