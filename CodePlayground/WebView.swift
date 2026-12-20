import SwiftUI
import WebKit

// MARK: - 原生层与网页编辑器之间的桥接

final class EditorController: ObservableObject {
    weak var webView: WKWebView?
    @Published var isReady = false

    /// 读取编辑器当前内容
    func getCode(completion: @escaping (String) -> Void) {
        guard let webView = webView else {
            completion("")
            return
        }
        webView.evaluateJavaScript("window.editorBridge ? window.editorBridge.getCode() : ''") { result, _ in
            let code = result as? String ?? ""
            DispatchQueue.main.async {
                completion(code)
            }
        }
    }

    /// 写入代码内容
    func setCode(_ code: String) {
        evaluate("window.editorBridge && window.editorBridge.setCode(\(jsString(code)))")
    }

    /// 切换语法高亮语言
    func setLanguage(_ language: CodeLanguage) {
        evaluate("window.editorBridge && window.editorBridge.setLanguage(\(jsString(language.rawValue)))")
    }

    private func evaluate(_ script: String) {
        guard let webView = webView else { return }
        DispatchQueue.main.async {
            webView.evaluateJavaScript(script, completionHandler: nil)
        }
    }

    /// 把 Swift 字符串转成可以安全嵌入 JS 的字面量
    private func jsString(_ value: String) -> String {
        let data = try? JSONEncoder().encode(value)
        return String(data: data ?? Data("\"\"".utf8), encoding: .utf8) ?? "\"\""
    }
}

// MARK: - 编辑器 WKWebView

struct EditorWebView: UIViewRepresentable {
    let url: URL
    let controller: EditorController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.105, alpha: 1)
        webView.scrollView.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.105, alpha: 1)
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        context.coordinator.controller.webView = webView
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let controller: EditorController
        init(controller: EditorController) {
            self.controller = controller
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.controller.isReady = true
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.controller.isReady = true
            }
        }
    }
}

// MARK: - 工具：找到 WKWebView 所在的视图控制器

extension UIView {
    var topViewController: UIViewController? {
        var responder: UIResponder? = self
        while let next = responder?.next {
            if let vc = next as? UIViewController { return vc }
            responder = next
        }
        return nil
    }
}