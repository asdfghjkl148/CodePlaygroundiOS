import Foundation
import Combine

// MARK: - 运行结果

struct RunResult {
    let stdout: String
    let stderr: String
    let compileOutput: String
    let statusDescription: String
    let statusId: Int
    let time: String?
    let message: String?

    var isSuccess: Bool { statusId == 3 }
}

enum RunnerError: LocalizedError {
    case invalidResponse
    case http(Int, String?)
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "无法解析在线运行服务返回的数据"
        case .http(let code, let message):
            if code == 429 {
                return "运行请求太频繁，请等几秒再试"
            }
            if let message = message, !message.isEmpty {
                return "运行服务返回错误（\(code)）：\(message)"
            }
            return "运行服务返回错误（HTTP \(code)）"
        case .server(let message):
            return message
        }
    }
}

// MARK: - 在线编译运行（Judge0 公共接口）

/// Python / C++ / Java / C# 通过 Judge0 公共服务在云端编译运行。
/// JavaScript 不走这里，而是在 App 内的网页预览里本地执行。
struct Judge0Runner {
    private static let endpoint = URL(string: "https://ce.judge0.com/submissions?base64_encoded=false&wait=true")!

    static func run(language: CodeLanguage, code: String, stdin: String) async throws -> RunResult {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let payload: [String: Any] = [
            "source_code": code,
            "language_id": language.judge0LanguageId,
            "stdin": stdin
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw RunnerError.server("无法连接在线运行服务，请检查网络后重试。\n\(error.localizedDescription)")
        }

        guard let http = response as? HTTPURLResponse else {
            throw RunnerError.invalidResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            var detail: String?
            if let dict = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
                if let message = dict["message"] as? String {
                    detail = message
                } else if let error = dict["error"] as? String {
                    detail = error
                }
            }
            throw RunnerError.http(http.statusCode, detail)
        }

        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            throw RunnerError.invalidResponse
        }

        let status = object["status"] as? [String: Any]

        return RunResult(
            stdout: object["stdout"] as? String ?? "",
            stderr: object["stderr"] as? String ?? "",
            compileOutput: object["compile_output"] as? String ?? "",
            statusDescription: status?["description"] as? String ?? "未知状态",
            statusId: status?["id"] as? Int ?? 0,
            time: object["time"] as? String,
            message: object["message"] as? String
        )
    }
}

// MARK: - 运行状态管理

final class RunModel: ObservableObject {
    @Published var isRunning = false
    @Published var output = ""
    @Published var statusText = ""
    @Published var isError = false

    func clear() {
        guard !isRunning else { return }
        output = ""
        statusText = ""
        isError = false
    }

    func run(language: CodeLanguage, code: String, stdin: String) {
        guard !isRunning else { return }
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            isError = true
            statusText = "没有可运行的代码"
            output = "请先在编辑器里写一些代码，再点「运行」。"
            return
        }

        isRunning = true
        isError = false
        output = ""
        statusText = "正在云端编译运行…"

        Task { @MainActor in
            do {
                let result = try await Judge0Runner.run(language: language, code: code, stdin: stdin)
                self.apply(result)
            } catch {
                self.isRunning = false
                self.isError = true
                self.statusText = "运行失败"
                self.output = error.localizedDescription
            }
        }
    }

    private func apply(_ result: RunResult) {
        isRunning = false

        var sections: [String] = []

        let compile = result.compileOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !compile.isEmpty {
            sections.append("【编译输出】\n" + compile)
        }

        let stderr = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        if !stderr.isEmpty {
            sections.append("【标准错误】\n" + stderr)
        }

        if !result.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            sections.append("【运行输出】\n" + result.stdout.trimmingCharacters(in: .newlines))
        }

        if sections.isEmpty {
            if let message = result.message, !message.isEmpty {
                sections.append(message)
            } else if !result.isSuccess {
                sections.append(result.statusDescription)
            } else {
                sections.append("(程序运行结束，没有输出)")
            }
        }

        output = sections.joined(separator: "\n\n")
        isError = !result.isSuccess

        if result.isSuccess {
            if let time = result.time, !time.isEmpty {
                statusText = "运行完成 · \(time)s"
            } else {
                statusText = "运行完成"
            }
        } else {
            statusText = result.statusDescription
        }
    }
}

// MARK: - JavaScript 网页预览 / 导出 HTML

enum JSPageBuilder {

    /// 把用户的 JavaScript 代码包装成一个完整、可独立打开的 HTML 页面。
    /// 页面底部自带一个半透明控制台面板，显示 console.log / 运行错误。
    static func makeHTML(code: String) -> String {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        if lower.hasPrefix("<!doctype") || lower.hasPrefix("<html") || lower.contains("<body") {
            // 用户直接写了完整 HTML，原样预览 / 导出
            return code
        }

        let escaped = code.replacingOccurrences(
            of: "</script",
            with: "<\\/script",
            options: [.caseInsensitive]
        )

        return """
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
        <title>CodePlayground · 网页预览</title>
        <style>
          html, body { margin: 0; padding: 0; background: #0f1018; color: #e8e8f2; font-family: -apple-system, "PingFang SC", sans-serif; }
          body { min-height: 100vh; padding-bottom: 96px; box-sizing: border-box; }
          #cp-console { position: fixed; left: 0; right: 0; bottom: 0; z-index: 2147483647; background: rgba(13, 14, 22, 0.94); border-top: 1px solid rgba(255, 255, 255, 0.10); font-family: ui-monospace, "SF Mono", Menlo, Consolas, monospace; font-size: 12px; color: #cfd3e6; max-height: 42vh; display: flex; flex-direction: column; backdrop-filter: blur(14px); -webkit-backdrop-filter: blur(14px); }
          #cp-console.collapsed .cp-body { display: none; }
          .cp-head { display: flex; align-items: center; justify-content: space-between; padding: 8px 12px; border-bottom: 1px solid rgba(255, 255, 255, 0.06); font-size: 11px; letter-spacing: 0.4px; color: #9aa0bd; }
          .cp-head span { display: flex; align-items: center; gap: 6px; }
          .cp-dot { width: 7px; height: 7px; border-radius: 50%; background: #7aa2f7; display: inline-block; }
          .cp-btn { background: rgba(255, 255, 255, 0.08); border: none; color: #cfd3e6; border-radius: 8px; padding: 5px 10px; font-size: 11px; margin-left: 6px; }
          .cp-body { overflow-y: auto; padding: 6px 12px 12px; -webkit-overflow-scrolling: touch; }
          .cp-line { padding: 2px 0; white-space: pre-wrap; word-break: break-word; line-height: 1.5; }
          .cp-error { color: #ff7b8a; }
          .cp-warn { color: #ffc777; }
          .cp-info { color: #7dcfff; }
          .cp-empty { color: #565b78; }
        </style>
        </head>
        <body>
        <div id="cp-console">
          <div class="cp-head">
            <span><i class="cp-dot"></i>控制台输出</span>
            <span>
              <button class="cp-btn" onclick="document.getElementById('cp-log').innerHTML='';document.getElementById('cp-console').classList.remove('collapsed');">清空</button>
              <button class="cp-btn" onclick="document.getElementById('cp-console').classList.toggle('collapsed');">收起</button>
            </span>
          </div>
          <div class="cp-body"><div id="cp-log"><div class="cp-line cp-empty">console.log 的输出会显示在这里…</div></div></div>
        </div>
        <script>
        (function () {
          var logEl = document.getElementById('cp-log');
          var booted = false;
          function stringify(value) {
            if (typeof value === 'string') return value;
            if (value instanceof Error) return value.message;
            try { return JSON.stringify(value); } catch (e) { return String(value); }
          }
          function add(kind, args) {
            if (!booted) { logEl.innerHTML = ''; booted = true; }
            var line = document.createElement('div');
            line.className = 'cp-line ' + (kind === 'error' ? 'cp-error' : kind === 'warn' ? 'cp-warn' : kind === 'info' ? 'cp-info' : '');
            var parts = [];
            for (var i = 0; i < args.length; i++) { parts.push(stringify(args[i])); }
            line.textContent = parts.join(' ');
            logEl.appendChild(line);
            while (logEl.children.length > 300) { logEl.removeChild(logEl.firstChild); }
            logEl.parentNode.scrollTop = logEl.parentNode.scrollHeight;
          }
          var nativeConsole = window.console || {};
          window.console = {
            log: function () { add('log', arguments); if (nativeConsole.log) { nativeConsole.log.apply(nativeConsole, arguments); } },
            info: function () { add('info', arguments); },
            debug: function () { add('log', arguments); },
            warn: function () { add('warn', arguments); },
            error: function () { add('error', arguments); }
          };
          window.addEventListener('error', function (event) {
            add('error', [event.message || '运行时错误']);
          });
          window.addEventListener('unhandledrejection', function (event) {
            add('error', ['Promise 未处理异常: ' + stringify(event.reason)]);
          });
        })();
        </script>
        <script>
        \(escaped)
        </script>
        </body>
        </html>
        """
    }
}