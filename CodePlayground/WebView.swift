import SwiftUI
import WebKit

// MARK: - WebController：原生层与网页之间的桥接
/// 持有 WKWebView 引用，提供读取/写入代码、构造导出 HTML 的能力。
final class WebController: ObservableObject {
    weak var webView: WKWebView?
    var onReady: (() -> Void)?

    /// 读取网页代码框中的内容
    func getCode(completion: @escaping (String) -> Void) {
        webView?.evaluateJavaScript("document.getElementById('code').value") { result, _ in
            completion(result as? String ?? "")
        }
    }

    /// 把文本写入代码框（用于从文件 App 导入）
    func setCode(_ code: String, completion: (() -> Void)? = nil) {
        let js = "var c=document.getElementById('code');c.value=\(jsString(code));"
              + "c.dispatchEvent(new Event('input',{bubbles:true}));"
        webView?.evaluateJavaScript(js) { _, _ in completion?() }
    }

    /// 执行一段 JS（无返回值）
    func runJS(_ js: String) {
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    /// 把 Swift 字符串转成可安全嵌入 JS 的字面量（带引号）
    func jsString(_ s: String) -> String {
        let data = try? JSONEncoder().encode(s)
        return String(data: data ?? Data("\"\"".utf8), encoding: .utf8) ?? "\"\""
    }

    /// 与网页 exportHtml 一致的导出逻辑：完整 HTML 原样导出，纯代码包一层带控制台的模板
    func buildExportHtml(_ code: String) -> String {
        let lower = code.lowercased()
        if lower.contains("<html") || lower.contains("<!doctype") || lower.contains("<script") {
            return code
        }
        let esc = code.replacingOccurrences(of: "</script", with: "<\\/script", options: [.caseInsensitive])
        return """
        <!DOCTYPE html>
        <html lang="zh-CN"><head><meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Code Playground 导出</title>
        <style>body{margin:0;background:#1e1e2e;color:#e6e6e6;font:14px/1.5 ui-monospace,Menlo,Consolas,monospace;padding:12px;}#log{white-space:pre-wrap;word-break:break-word;}</style></head><body>
        <pre id="log"></pre>
        <script>
        (function(){var log=document.getElementById("log");
        function out(s){log.textContent+=s+"\\n";}
        var console={log:function(){out(Array.prototype.slice.call(arguments).join(" "));},info:function(){out(Array.prototype.slice.call(arguments).join(" "));},warn:function(){out("⚠ "+Array.prototype.slice.call(arguments).join(" "));},error:function(){out("✗ "+Array.prototype.slice.call(arguments).join(" "));}};
        window.console=console;
        try{
        \(esc)
        }catch(e){out("错误: "+e);}
        })();
        </script></body></html>
        """
    }
}

// MARK: - SwiftUI 包装的 WKWebView
struct WebView: UIViewRepresentable {
    let url: URL
    let controller: WebController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // 允许本地 file:// 页面内的资源访问
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.scrollView.bounces = false
        webView.backgroundColor = UIColor.systemBackground
        webView.isOpaque = false

        context.coordinator.controller.webView = webView
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    // MARK: Coordinator
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let controller: WebController
        init(controller: WebController) { self.controller = controller }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            controller.onReady?()
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            controller.onReady?()
        }

        // window.alert
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            guard let vc = webView.topViewController else { completionHandler(); return }
            let ac = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            ac.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
            vc.present(ac, animated: true)
        }

        // window.confirm
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            guard let vc = webView.topViewController else { completionHandler(false); return }
            let ac = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            ac.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
            ac.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
            vc.present(ac, animated: true)
        }

        // window.prompt
        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            guard let vc = webView.topViewController else { completionHandler(nil); return }
            let ac = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            ac.addTextField { $0.text = defaultText }
            ac.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(nil) })
            ac.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(ac.textFields?.first?.text) })
            vc.present(ac, animated: true)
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
