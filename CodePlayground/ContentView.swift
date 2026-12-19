import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var controller = WebController()
    @State private var showImporter = false
    @State private var showShare = false
    @State private var shareItems: [Any] = []
    @State private var isFullscreen = false
    @State private var toast: String?

    var body: some View {
        ZStack {
            if isFullscreen {
                editorView
                    .ignoresSafeArea()
            } else {
                VStack(spacing: 0) {
                    toolbar
                    editorView
                }
            }
        }
        .statusBar(hidden: isFullscreen)
        .sheet(isPresented: $showShare) {
            ActivityView(items: shareItems)
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.plainText, .sourceCode, .html, .pythonScript],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
        .overlay(alignment: .bottom) {
            if let toast = toast {
                Text(toast)
                    .font(.footnote)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: toast)
    }

    private var editorView: some View {
        WebView(url: htmlURL, controller: controller)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(uiColor: .systemBackground))
    }

    private var toolbar: some View {
        HStack(spacing: 6) {
            Label("代码游乐场", systemImage: "chevron.left.forwardslash.chevron.right")
                .font(.headline)
                .lineLimit(1)
            Spacer(minLength: 4)
            ToolButton(icon: "folder.badge.plus", title: "导入") { showImporter = true }
            ToolButton(icon: "square.and.arrow.up", title: "分享代码") { exportCode() }
            ToolButton(icon: "arrow.up.left.and.arrow.down.right", title: "全屏") { withAnimation { isFullscreen = true } }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) {
            Rectangle().frame(height: 0.5).foregroundColor(.separator)
        }
    }

    private var htmlURL: URL {
        // www 作为 folder reference 复制到 bundle，保留 www/ 目录层级
        guard let url = Bundle.main.url(forResource: "code-playground", withExtension: "html", subdirectory: "www")
              ?? Bundle.main.url(forResource: "code-playground", withExtension: "html") else {
            fatalError("缺少资源 www/code-playground.html，请确认 www 目录以 Folder Reference（蓝色）加入 Copy Bundle Resources")
        }
        return url
    }

    private func exportCode() {
        controller.getCode { [weak self] code in
            guard let self = self else { return }
            let html = self.controller.buildExportHtml(code)
            let tmp = FileManager.default.temporaryDirectory
                .appendingPathComponent("code-playground.html")
            do {
                try html.write(to: tmp, atomically: true, encoding: .utf8)
                DispatchQueue.main.async {
                    self.shareItems = [tmp]
                    self.showShare = true
                }
            } catch {
                self.flash("导出失败: \(error.localizedDescription)")
            }
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                controller.setCode(text) { [weak self] in
                    self?.flash("已导入 \(url.lastPathComponent)")
                }
            } catch {
                flash("导入失败: \(error.localizedDescription)")
            }
        case .failure(let error):
            flash("导入失败: \(error.localizedDescription)")
        }
    }

    private func flash(_ message: String) {
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            if self?.toast == message { self?.toast = nil }
        }
    }
}

// MARK: - 小工具栏按钮
private struct ToolButton: View {
    let icon: String
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 17))
                Text(title).font(.system(size: 10))
            }
            .frame(minWidth: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundColor(.primary)
    }
}

// MARK: - 系统分享面板
private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
