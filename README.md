# code Integrated Development Environment · iOS 版源码

把「多语言网页代码编辑器」打包成原生 iOS App 的完整 Xcode 项目。

- **最低系统**：iOS 16.0
- **支持设备**：iPhone + iPad（自动适配横竖屏）
- **架构**：SwiftUI 外壳 + WKWebView 加载 `www/` 里的网页编辑器
- **语言**：Python / C++ / JavaScript / Lua 本地离线；Java / C# / Go / Rust / PHP / Swift 联网编译
- **分发方式**：GitHub Actions 云 Mac 编译出**未签名 IPA** → Windows 上用 Sideloadly 签名侧载 → 不上 App Store

## 目录结构（完整 Xcode 项目）

```
CodePlaygroundiOS/
├── .gitignore                       # 排除构建产物、签名材料
├── README.md                        # 本说明
├── .github/
│   └── workflows/
│       └── build.yml                # 云 Mac 编译未签名 IPA
├── CodePlayground.xcodeproj/
│   ├── project.pbxproj              # 工程配置（iOS 16 目标）
│   └── xcshareddata/
│       └── xcschemes/
│           └── CodePlayground.xcscheme   # 共享 scheme（CI 编译必需）
└── CodePlayground/
    ├── App.swift                    # @main 入口 + 横竖屏控制
    ├── ContentView.swift            # 主界面 + 工具栏（导入/分享/全屏）
    ├── WebView.swift                # WKWebView 封装 + JS 桥接
    ├── Info.plist                   # 应用配置
    ├── Assets.xcassets/             # 图标、主题色
    └── www/                         # 网页资源目录（Folder Reference）
        └── code-playground.html     # 完整网页编辑器（1.8MB，内置所有引擎）
```

## 三步拿到 IPA

### 第 1 步：上传 GitHub

在 https://github.com/new 新建一个**空仓库**（不要勾 README），然后在本目录执行：

```bash
cd CodePlaygroundiOS
git init
git add .
git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/你的用户名/仓库名.git
git push -u origin main
```

隐藏的 `.github/`、`.gitignore` 会被 `git add .` 自动包含。

### 第 2 步：云端编译未签名 IPA

1. 进入仓库 **Actions** 标签页。
2. 左侧选「**构建未签名 IPA**」→ 右侧点 **Run workflow** → 确认运行。
3. 等待编译完成（几分钟）。workflow 使用 `CODE_SIGNING_ALLOWED=NO`，**不需要任何证书、描述文件、Secrets、开发者账号**。
4. 编译完成后，在该次运行页面底部 **Artifacts** 下载 `CodePlayground-unsigned-IPA`（zip 包，解压得到 `CodePlayground-unsigned.ipa`）。

> 也可以推送代码到 main 或打 `v*` 标签自动触发。GitHub 免费额度个人用足够。

### 第 3 步：Windows 上用 Sideloadly 签名侧载

1. Windows 安装 **Sideloadly**（https://sideloadly.io/ ），同时安装 **iTunes**（提供 Apple 设备驱动与依赖）。
2. 用数据线把 iPhone 连到电脑，手机上点「信任此电脑」。
3. 打开 Sideloadly：
   - **IPA** 栏选择下载的 `CodePlayground-unsigned.ipa`
   - **Apple ID** 填你的 Apple ID（建议用专门的小号，别用主账号；免费账号即可，无需开发者账号）
   - 填上该 Apple ID 的密码 / app 专用密码
4. 点 **Start** 开始签名并安装。首次会要求输入 Apple ID 密码/验证码。
5. 安装完成后，手机上可能出现证书提示：到 **设置 → 通用 → VPN与设备管理 → 你的 Apple ID → 信任**。

**免费 Apple ID 签名限制**：App 有效期 **7 天**，到期后需重新用 Sideloadly 签名安装（或用 AltStore 自动续签）。这是苹果对免费账号的限制，与 App 本身无关。

## 常见问题

**Q：workflow 编译失败，提示找不到 scheme？**
A：确认 `CodePlayground.xcodeproj/xcshareddata/xcschemes/CodePlayground.xcscheme` 存在。已随项目提供，勿删。

**Q：Sideloadly 提示 IPA 签名无效 / 无法安装？**
A：本工作流产出的是**未签名** IPA，Sideloadly 会用自己的证书重签，属正常流程。若失败，检查 Apple ID 密码、app 专用密码是否正确，手机是否信任电脑。

**Q：运行时白屏？**
A：确认 `www/code-playground.html` 存在，且 `www` 目录在 Build Phases → Copy Bundle Resources 里（已配置好）。

**Q：在线语言（Java/C# 等）不能用？**
A：这些依赖 Piston 在线编译，需联网。离线请用 Python/C++/JS/Lua。

**Q：想本地 Mac 编译？**
A：用 Xcode 15+ 打开 `CodePlayground.xcodeproj`，选 Target → Signing → 勾 Automatically manage signing → 选 Team → 点 Run。
