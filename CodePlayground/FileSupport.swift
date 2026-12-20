import SwiftUI
import UniformTypeIdentifiers

/// 用于「打开文件」和「导出文件」的纯文本文档
struct TextFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText, .sourceCode, .html] }

    var text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let string = String(data: data, encoding: .utf8) {
            text = string
        } else {
            text = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}