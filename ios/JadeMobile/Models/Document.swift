import Foundation
import SwiftUI
import UniformTypeIdentifiers

final class MarkdownDocument: ObservableObject, Identifiable {
    let id = UUID()
    @Published var name: String
    @Published var content: String
    @Published var isModified: Bool = false
    var fileURL: URL?

    init(name: String = "Untitled.md", content: String = "", fileURL: URL? = nil) {
        self.name = name
        self.content = content
        self.fileURL = fileURL
    }

    func save() throws {
        guard let url = fileURL else { return }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        try content.write(to: url, atomically: true, encoding: .utf8)
        isModified = false
    }

    static func load(from url: URL) throws -> MarkdownDocument {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let content = try String(contentsOf: url, encoding: .utf8)
        let name = url.lastPathComponent
        return MarkdownDocument(name: name, content: content, fileURL: url)
    }
}

extension UTType {
    static let markdown = UTType(importedAs: "net.daringfireball.markdown")
}
