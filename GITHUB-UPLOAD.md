# 上传到 GitHub · 快速指南

本项目已配置好 GitHub Actions 云端编译（`.github/workflows/build.yml`）：上传后点一下 Run workflow，即可产出**未签名 IPA**，再拿去 Sideloadly 签名侧载。**不需要开发者账号、证书、描述文件、Secrets。**

## 方式一：命令行（推荐，一条不漏）

### 1. 在 GitHub 建仓库
打开 https://github.com/new，仓库名随意（如 `code IDE-ios`），**不要**勾选 "Initialize this repository with a README"，点 Create repository。

### 2. 本地推送
在本项目目录（含 `.github`、`.gitignore` 等所有文件）执行，把 `你的用户名` 和 `仓库名` 换成自己的：

```bash
cd CodePlaygroundiOS

git init
git add .
git commit -m "Initial commit: code Integrated Development Environment iOS"
git branch -M main
git remote add origin https://github.com/你的用户名/仓库名.git
git push -u origin main
```

> 认证：HTTPS 方式用浏览器弹窗或 PAT（个人访问令牌）登录。也可改用 SSH：
> `git remote add origin git@github.com:你的用户名/仓库名.git`

### 3. 确认隐藏文件被包含
`git add .` 会自动包含隐藏的 `.github/` 和 `.gitignore`。推送前用 `git status` 确认两者都在列表里。

## 方式二：网页拖拽上传（无需命令行）

1. 解压 `CodePlaygroundiOS.zip`。
2. GitHub 新建仓库时勾选 "Initialize with a README"。
3. 进仓库点 **Add file → Upload files**，把解压后**所有文件和文件夹**拖进去（包括隐藏的 `.github` 文件夹——macOS 按 `Cmd+Shift+.` 显示隐藏文件）。

## 上传后：云端出 IPA

1. **Actions** 标签 → 「构建未签名 IPA」→ **Run workflow**。
2. 等待编译完成（几分钟，无需任何 Secrets）。
3. 运行结果页底部 **Artifacts** 下载 `CodePlayground-unsigned-IPA`，解压得到 `CodePlayground-unsigned.ipa`。
4. Windows 上用 **Sideloadly** 打开该 IPA，填 Apple ID 签名，安装到 iPhone（详见 README）。

## 上传前检查清单

- [ ] `CodePlayground.xcodeproj/project.pbxproj` 存在
- [ ] `CodePlayground.xcodeproj/xcshareddata/xcschemes/CodePlayground.xcscheme` 存在（CI 编译必需）
- [ ] `App.swift`、`ContentView.swift`、`WebView.swift`、`Languages.swift`、`Runner.swift`、`PreviewView.swift`、`FileSupport.swift`、`Info.plist` 齐全
- [ ] `www/editor.html`、`www/editor.css`、`www/editor.js`、`www/lib/` 存在
- [ ] `.github/workflows/build.yml` 存在（隐藏文件夹）
- [ ] `.gitignore` 存在（隐藏文件）
- [ ] `Assets.xcassets/` 整个文件夹齐全
