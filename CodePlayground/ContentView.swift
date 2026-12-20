import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var editor = EditorController()
    @StateObject private var runner = RunModel()

    @State private var language: CodeLanguage = .python
    @State private var codeStore: [CodeLanguage: String]
    @State private var didLoadInitial = false

    @State private var showImporter = false
    @State private var showExporter = false
    @State private var exportDoc: TextFileDocument?
    @State private var exportType: UTType = .plainText
    @State private var exportName: String = "main.py"

    @State private var showPreview = false
    @State private var previewHTML: String = ""

    @State private var showOutput = false
    @State private var stdinText = ""
    @State private var currentFileName: String?
    @State private var toast: String?

    init() {
        var store: [CodeLanguage: String] = [:]
        for item in CodeLanguage.allCases {
            store[item] = item.starterCode
        }
        _codeStore = State(initialValue: store)
    }

    var body: some View {
        ZStack {
            backgroundView

            VStack(spacing: 0) {
                headerView
                languageBar
                editorArea

                if showOutput {
                    outputPanel
                }

                actionBar
            }
        }
        .preferredColorScheme(.dark)
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.plainText, .sourceCode, .html, .data],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDoc,
            contentType: exportType,
            defaultFilename: exportName
        ) { result in
            handleExport(result)
        }
        .sheet(isPresented: $showPreview) {
            PreviewView(html: previewHTML) {
                showPreview = false
            }
        }
        .overlay(alignment: .bottom) {
            toastView
        }
        .animation(.easeInOut(duration: 0.2), value: toast)
        .onChange(of: editor.isReady) { ready in
            if ready && !didLoadInitial {
                didLoadInitial = true
                editor.setLanguage(language)
                editor.setCode(codeStore[language] ?? language.starterCode)
            }
        }
    }

    // MARK: - 背景

    private var backgroundView: some View {
        LinearGradient(
            colors: [
                Color(red: 0.07, green: 0.075, blue: 0.12),
                Color(red: 0.035, green: 0.035, blue: 0.06)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    // MARK: - 顶部标题栏

    private var headerView: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.48, green: 0.64, blue: 0.98),
                                Color(red: 0.73, green: 0.55, blue: 0.98)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 32, height: 32)
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("代码游乐场")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Text("CodePlayground · 移动编程实验室")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.45))
            }

            Spacer(minLength: 4)

            Menu {
                Button {
                    showImporter = true
                } label: {
                    Label("打开文件", systemImage: "folder")
                }

                Button {
                    exportCurrentCode()
                } label: {
                    Label("导出代码文件", systemImage: "square.and.arrow.up")
                }

                if language == .javascript {
                    Button {
                        exportHTML()
                    } label: {
                        Label("导出 HTML", systemImage: "globe")
                    }

                    Button {
                        runJavaScriptPreview()
                    } label: {
                        Label("网页预览", systemImage: "safari")
                    }
                }

                Divider()

                Button {
                    runner.clear()
                } label: {
                    Label("清空输出", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 21, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    // MARK: - 语言切换栏

    private var languageBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CodeLanguage.allCases) { item in
                    languageChip(item)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
    }

    private func languageChip(_ item: CodeLanguage) -> some View {
        let selected = item == language
        return Button {
            switchLanguage(to: item)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: item.iconName)
                    .font(.system(size: 12, weight: .semibold))
                Text(item.title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .foregroundColor(selected ? Color(red: 0.07, green: 0.08, blue: 0.14) : Color.white.opacity(0.78))
            .background(
                Capsule(style: .continuous)
                    .fill(
                        selected
                        ? AnyShapeStyle(
                            LinearGradient(
                                colors: [item.accent, item.accent.opacity(0.72)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        : AnyShapeStyle(Color.white.opacity(0.07))
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(selected ? Color.white.opacity(0.35) : Color.white.opacity(0.09), lineWidth: 0.8)
            )
            .shadow(color: selected ? item.accent.opacity(0.35) : Color.clear, radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 代码编辑器

    private var editorArea: some View {
        EditorWebView(url: editorURL, controller: editor)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var editorURL: URL {
        if let url = Bundle.main.url(forResource: "editor", withExtension: "html", subdirectory: "www") {
            return url
        }
        if let url = Bundle.main.url(forResource: "editor", withExtension: "html") {
            return url
        }
        return Bundle.main.bundleURL
    }

    // MARK: - 输出面板

    private var outputPanel: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: runner.isError ? "xmark.octagon.fill" : (runner.isRunning ? "hourglass" : "terminal.fill"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(runner.isError ? Color(red: 1.0, green: 0.45, blue: 0.52) : Color(red: 0.48, green: 0.64, blue: 0.98))

                Text(runner.statusText.isEmpty ? "输出" : runner.statusText)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.75))
                    .lineLimit(1)

                Spacer()

                Button {
                    runner.clear()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.55))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    showOutput = false
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.55))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 6)

            HStack(spacing: 6) {
                Image(systemName: "keyboard")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.4))

                TextField("标准输入 stdin（可选，运行前填写）", text: $stdinText)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.white.opacity(0.85))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.white.opacity(0.06))
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            ScrollView {
                Text(outputText)
                    .font(.system(size: 12.5, design: .monospaced))
                    .foregroundColor(runner.isError ? Color(red: 1.0, green: 0.62, blue: 0.66) : Color.white.opacity(0.88))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
            }
        }
        .frame(height: 226)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(red: 0.075, green: 0.08, blue: 0.125).opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
    }

    private var outputText: String {
        if !runner.output.isEmpty {
            return runner.output
        }
        if runner.isRunning {
            return "正在运行…"
        }
        return "点击「运行」查看输出"
    }

    // MARK: - 底部操作栏

    private var actionBar: some View {
        HStack(spacing: 10) {
            Button {
                showOutput.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "terminal")
                        .font(.system(size: 13, weight: .semibold))
                    Text(showOutput ? "收起输出" : "输出")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.85))
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                )
            }
            .buttonStyle(.plain)

            if language == .javascript {
                Button {
                    runJavaScriptPreview()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "safari.fill")
                            .font(.system(size: 13, weight: .semibold))
                        Text("预览")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                    )
                }
                .buttonStyle(.plain)
            }

            Button {
                runCode()
            } label: {
                HStack(spacing: 8) {
                    if runner.isRunning {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(Color(red: 0.07, green: 0.08, blue: 0.14))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "play.fill")
                            .font(.system(size: 13, weight: .bold))
                    }
                    Text(runner.isRunning ? "运行中…" : "运行")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundColor(Color(red: 0.06, green: 0.07, blue: 0.13))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.52, green: 0.68, blue: 0.99),
                                    Color(red: 0.74, green: 0.62, blue: 0.99)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
                .opacity(runner.isRunning ? 0.7 : 1.0)
            }
            .buttonStyle(.plain)
            .disabled(runner.isRunning)
        }
        .padding(.horizontal, 12)
        .padding(.top, 2)
        .padding(.bottom, 8)
        .background(Color(red: 0.045, green: 0.048, blue: 0.08).opacity(0.98))
    }

    // MARK: - 轻提示

    @ViewBuilder
    private var toastView: some View {
        if let toast = toast {
            Text(toast)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.black.opacity(0.82))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 0.8)
                )
                .padding(.bottom, 78)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: - 操作逻辑

    private func switchLanguage(to newLanguage: CodeLanguage) {
        guard newLanguage != language, !runner.isRunning else { return }
        let oldLanguage = language
        let targetName = newLanguage.title
        editor.getCode { code in
            codeStore[oldLanguage] = code
            language = newLanguage
            let targetCode = codeStore[newLanguage] ?? newLanguage.starterCode
            editor.setLanguage(newLanguage)
            editor.setCode(targetCode)
            currentFileName = nil
            flash("已切换到 \(targetName)")
        }
    }

    private func runCode() {
        guard !runner.isRunning else { return }
        editor.getCode { code in
            if language == .javascript {
                previewHTML = JSPageBuilder.makeHTML(code: code)
                showPreview = true
                return
            }
            let lang = language
            let stdin = stdinText
            showOutput = true
            runner.run(language: lang, code: code, stdin: stdin)
        }
    }

    private func runJavaScriptPreview() {
        editor.getCode { code in
            if code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                flash("先写一点 JavaScript 代码吧")
                return
            }
            previewHTML = JSPageBuilder.makeHTML(code: code)
            showPreview = true
        }
    }

    private func exportCurrentCode() {
        editor.getCode { code in
            let lang = language
            exportDoc = TextFileDocument(text: code)
            exportType = UTType(filenameExtension: lang.fileExtension) ?? .plainText
            exportName = currentFileName ?? lang.defaultFileName
            showExporter = true
        }
    }

    private func exportHTML() {
        editor.getCode { code in
            exportDoc = TextFileDocument(text: JSPageBuilder.makeHTML(code: code))
            exportType = .html
            exportName = "playground.html"
            showExporter = true
        }
    }

    private func handleExport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            flash("已导出 \(url.lastPathComponent)")
        case .failure(let error):
            flash("导出失败：\(error.localizedDescription)")
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }

            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                let ext = url.pathExtension.lowercased()

                if ext == "html" || ext == "htm" {
                    previewHTML = text
                    showPreview = true
                    flash("已打开网页 \(url.lastPathComponent)")
                    return
                }

                let detected = CodeLanguage.detect(fileExtension: ext) ?? language

                if detected == language {
                    editor.setCode(text)
                    currentFileName = url.lastPathComponent
                    flash("已打开 \(url.lastPathComponent)")
                } else {
                    let oldLanguage = language
                    editor.getCode { oldCode in
                        codeStore[oldLanguage] = oldCode
                        language = detected
                        editor.setLanguage(detected)
                        editor.setCode(text)
                        currentFileName = url.lastPathComponent
                        flash("已打开 \(url.lastPathComponent)（\(detected.title)）")
                    }
                }
            } catch {
                flash("打开失败：\(error.localizedDescription)")
            }

        case .failure(let error):
            flash("打开失败：\(error.localizedDescription)")
        }
    }

    private func flash(_ message: String) {
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if toast == message {
                toast = nil
            }
        }
    }
}