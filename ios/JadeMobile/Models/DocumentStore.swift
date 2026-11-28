import Foundation
import SwiftUI

final class DocumentStore: ObservableObject {
    @Published var documents: [MarkdownDocument] = []
    @Published var activeDocument: MarkdownDocument?
    @Published var recentURLs: [URL] = []

    private let recentsKey = "jade_recent_files"
    private let maxRecents = 20

    init() {
        loadRecents()
    }

    func newDocument() {
        let doc = MarkdownDocument()
        documents.append(doc)
        activeDocument = doc
    }

    func open(url: URL) {
        if let existing = documents.first(where: { $0.fileURL == url }) {
            activeDocument = existing
            return
        }
        do {
            let doc = try MarkdownDocument.load(from: url)
            documents.append(doc)
            activeDocument = doc
            addToRecents(url)
        } catch {
            // Errors surfaced by the caller's UI
        }
    }

    func close(_ document: MarkdownDocument) {
        documents.removeAll { $0.id == document.id }
        if activeDocument?.id == document.id {
            activeDocument = documents.last
        }
    }

    func saveActive() {
        guard let doc = activeDocument else { return }
        try? doc.save()
    }

    private func addToRecents(_ url: URL) {
        recentURLs.removeAll { $0 == url }
        recentURLs.insert(url, at: 0)
        if recentURLs.count > maxRecents {
            recentURLs = Array(recentURLs.prefix(maxRecents))
        }
        persistRecents()
    }

    private func loadRecents() {
        guard let bookmarks = UserDefaults.standard.array(forKey: recentsKey) as? [Data] else { return }
        recentURLs = bookmarks.compactMap { data in
            var stale = false
            return try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale)
        }
    }

    private func persistRecents() {
        let bookmarks = recentURLs.compactMap { url in
            try? url.bookmarkData(options: .minimalBookmark)
        }
        UserDefaults.standard.set(bookmarks, forKey: recentsKey)
    }
}
