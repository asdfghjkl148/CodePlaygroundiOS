import SwiftUI
import UniformTypeIdentifiers

/// 软件支持的 5 种编程语言
enum CodeLanguage: String, CaseIterable, Identifiable {
    case python
    case cpp
    case java
    case javascript
    case csharp

    var id: String { rawValue }

    /// 界面显示名称
    var title: String {
        switch self {
        case .python: return "Python"
        case .cpp: return "C++"
        case .java: return "Java"
        case .javascript: return "JavaScript"
        case .csharp: return "C#"
        }
    }

    /// 顶部语言切换芯片上的图标（SF Symbols）
    var iconName: String {
        switch self {
        case .python: return "curlybraces"
        case .cpp: return "gearshape.2.fill"
        case .java: return "cup.and.saucer.fill"
        case .javascript: return "bolt.fill"
        case .csharp: return "number"
        }
    }

    /// 每种语言的主题强调色
    var accent: Color {
        switch self {
        case .python: return Color(red: 0.31, green: 0.65, blue: 0.98)
        case .cpp: return Color(red: 0.45, green: 0.57, blue: 0.99)
        case .java: return Color(red: 0.97, green: 0.58, blue: 0.36)
        case .javascript: return Color(red: 0.96, green: 0.83, blue: 0.32)
        case .csharp: return Color(red: 0.64, green: 0.49, blue: 0.97)
        }
    }

    /// 对应的文件扩展名
    var fileExtension: String {
        switch self {
        case .python: return "py"
        case .cpp: return "cpp"
        case .java: return "java"
        case .javascript: return "js"
        case .csharp: return "cs"
        }
    }

    /// 默认导出文件名
    var defaultFileName: String {
        switch self {
        case .python: return "main.py"
        case .cpp: return "main.cpp"
        case .java: return "Main.java"
        case .javascript: return "main.js"
        case .csharp: return "Program.cs"
        }
    }

    /// Judge0 公共在线编译器对应的语言 ID
    var judge0LanguageId: Int {
        switch self {
        case .python: return 71
        case .cpp: return 54
        case .java: return 62
        case .javascript: return 63
        case .csharp: return 51
        }
    }

    /// 运行方式的简短提示
    var hint: String {
        switch self {
        case .python: return "云端运行 · Python 3"
        case .cpp: return "云端编译运行 · GCC C++"
        case .java: return "云端编译运行 · 类名需为 Main"
        case .javascript: return "本地网页预览 · 可导出 HTML"
        case .csharp: return "云端编译运行 · C# Mono"
        }
    }

    /// 第一次切换过去时的示例代码
    var starterCode: String {
        switch self {
        case .python:
            return """
            # Python · 点击「运行」，结果会显示在下方输出面板
            print("Hello, CodePlayground!")

            for i in range(1, 6):
                print(i, "x", i, "=", i * i)
            """
        case .cpp:
            return """
            // C++ · 点击「运行」在云端编译并执行
            #include <iostream>
            using namespace std;

            int main() {
                cout << "Hello, CodePlayground!" << endl;
                for (int i = 1; i <= 5; ++i) {
                    cout << i << " x " << i << " = " << i * i << endl;
                }
                return 0;
            }
            """
        case .java:
            return """
            // Java · 点击「运行」在云端编译并执行
            // 注意：公共类名必须叫 Main
            public class Main {
                public static void main(String[] args) {
                    System.out.println("Hello, CodePlayground!");
                    for (int i = 1; i <= 5; i++) {
                        System.out.println(i + " x " + i + " = " + (i * i));
                    }
                }
            }
            """
        case .javascript:
            return """
            // JavaScript · 点击「运行」或「预览」查看网页效果
            // console.log 的输出会显示在预览页的控制台里

            const style = document.createElement("style");
            style.textContent = `
              * { box-sizing: border-box; }
              body { margin: 0; font-family: -apple-system, "PingFang SC", sans-serif; background: radial-gradient(circle at 20% 10%, #2b2f66 0%, #101018 55%); color: #eceef8; min-height: 100vh; display: flex; align-items: center; justify-content: center; }
              .card { width: 86%; max-width: 340px; padding: 28px 24px; border-radius: 24px; background: rgba(255,255,255,0.08); border: 1px solid rgba(255,255,255,0.14); box-shadow: 0 24px 60px rgba(0,0,0,0.45); backdrop-filter: blur(18px); -webkit-backdrop-filter: blur(18px); text-align: center; }
              .card h1 { font-size: 21px; margin: 0 0 6px; }
              .card p { font-size: 13px; color: #aab0cc; margin: 0 0 18px; }
              #count { font-size: 54px; font-weight: 800; margin: 4px 0 18px; background: linear-gradient(120deg, #7aa2f7, #bb9af7); -webkit-background-clip: text; background-clip: text; color: transparent; }
              button { border: none; border-radius: 14px; padding: 12px 20px; font-size: 15px; font-weight: 600; color: #0d1020; background: linear-gradient(120deg, #7aa2f7, #9ece6a); margin: 0 5px; }
              button:active { transform: scale(0.96); }
            `;
            document.head.appendChild(style);

            const card = document.createElement("div");
            card.className = "card";
            card.innerHTML = `
              <h1>CodePlayground</h1>
              <p>JavaScript 网页预览</p>
              <div id="count">0</div>
              <button id="inc">点我 +1</button>
              <button id="reset">归零</button>
            `;
            document.body.appendChild(card);

            let count = 0;
            const countEl = card.querySelector("#count");

            function render() {
              countEl.textContent = count;
              console.log("当前计数:", count);
            }

            card.querySelector("#inc").addEventListener("click", () => { count++; render(); });
            card.querySelector("#reset").addEventListener("click", () => { count = 0; render(); });

            render();
            """
        case .csharp:
            return """
            // C# · 点击「运行」在云端编译并执行
            using System;

            class Program {
                static void Main() {
                    Console.WriteLine("Hello, CodePlayground!");
                    for (int i = 1; i <= 5; i++) {
                        Console.WriteLine("{0} x {0} = {1}", i, i * i);
                    }
                }
            }
            """
        }
    }

    /// 根据文件扩展名识别语言
    static func detect(fileExtension ext: String) -> CodeLanguage? {
        switch ext.lowercased() {
        case "py", "pyw":
            return .python
        case "cpp", "cc", "cxx", "c++", "hpp", "h", "hh":
            return .cpp
        case "java":
            return .java
        case "js", "mjs", "cjs", "jsx":
            return .javascript
        case "cs":
            return .csharp
        default:
            return nil
        }
    }
}