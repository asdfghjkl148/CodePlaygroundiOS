import SwiftUI
import WebKit
import UniformTypeIdentifiers

// MARK: - 网页预览页（JavaScript 运行结果）

struct PreviewView: View {
    let html: String
    let onClose: () -> Void

    @State private var reloadID = 0
    @State private var showExporter = false
    @State private var exportDoc: TextFileDocument?

    var body: some View {
        VStack(spacing: 0) {
            previewHeader
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 0.5)
            HTMLWebView(html: html, reloadID: reloadID)
                .ignoresSafeArea(edges: .bottom)
        }
        .background(Color(red: 0.055, green: 0.06, blue: 0.09).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .fileExporter(
            isPresented: $showExporter,
            document: exportDoc,
            contentType: .html,
            defaultFilename: "playground.html"
        ) { result in
            _ = result
        }
    }

    private var previewHeader: some View {
        HStack(spacing: 10) {
            Button("完成") {
                onClose()
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(Color(red: 0.52, green: 0.68, blue: 0.99))
            .frame(height: 34)

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "safari.fill")
                    .font(.system(size: 13, weight: .semibold))
                Text("网页预览")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundColor(.white)

            Spacer()

            Button {
                reloadID += 1
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                exportDoc = TextFileDocument(text: html)
                showExporter = true
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(red: 0.075, green: 0.078, blue: 0.12))
    }
}

// MARK: - 渲染 HTML 字符串的 WKWebView

struct HTMLWebView: UIViewRepresentable {
    let html: String
    let reloadID: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.06, green: 0.06, blue: 0.1, alpha: 1)
        webView.scrollView.backgroundColor = UIColor(red: 0.06, green: 0.06, blue: 0.1, alpha: 1)
        webView.scrollView.bounces = true
        webView.loadHTMLString(html, baseURL: nil)
        context.coordinator.lastKey = "\(reloadID)"
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let key = "\(reloadID)"
        if context.coordinator.lastKey != key {
            context.coordinator.lastKey = key
            webView.loadHTMLString(html, baseURL: nil)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var lastKey: String?

        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "好", style: .default) { _ in
                completionHandler()
            })
            webView.topViewController?.present(alert, animated: true)
        }

        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
                completionHandler(false)
            })
            alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
                completionHandler(true)
            })
            webView.topViewController?.present(alert, animated: true)
        }

        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            alert.addTextField { field in
                field.text = defaultText
            }
            alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
                completionHandler(nil)
            })
            alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })
            webView.topViewController?.present(alert, animated: true)
        }
    }
}