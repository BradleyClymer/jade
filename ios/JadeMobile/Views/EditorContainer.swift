import SwiftUI

struct EditorContainer: View {
    @ObservedObject var document: MarkdownDocument
    @EnvironmentObject var store: DocumentStore
    @Environment(\.horizontalSizeClass) var sizeClass
    @State private var viewMode: ViewMode = .split
    @State private var showPreview = false

    enum ViewMode: String, CaseIterable {
        case editor = "Editor"
        case split = "Split"
        case preview = "Preview"
    }

    var body: some View {
        VStack(spacing: 0) {
            if sizeClass == .regular {
                regularLayout
            } else {
                compactLayout
            }
            bottomBar
        }
        .background(JadeTheme.bgMain)
    }

    private var regularLayout: some View {
        HStack(spacing: 0) {
            switch viewMode {
            case .editor:
                editorPane
            case .split:
                editorPane
                Divider().background(JadeTheme.border)
                previewPane
            case .preview:
                previewPane
            }
        }
    }

    private var compactLayout: some View {
        ZStack {
            if showPreview {
                previewPane
            } else {
                editorPane
            }
        }
    }

    private var editorPane: some View {
        MarkdownEditor(text: $document.content) {
            document.isModified = true
        }
    }

    private var previewPane: some View {
        MarkdownPreview(markdown: document.content)
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            if sizeClass == .regular {
                Picker("", selection: $viewMode) {
                    ForEach(ViewMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 240)
            } else {
                Button(action: { showPreview.toggle() }) {
                    Image(systemName: showPreview ? "pencil" : "eye")
                        .foregroundStyle(JadeTheme.accent)
                }
            }

            Spacer()

            if document.isModified {
                Circle()
                    .fill(JadeTheme.accent)
                    .frame(width: 6, height: 6)
            }

            Text(wordCount)
                .font(.caption)
                .foregroundStyle(JadeTheme.textMuted)

            Button(action: { store.saveActive() }) {
                Image(systemName: "square.and.arrow.down")
                    .foregroundStyle(document.isModified ? JadeTheme.accent : JadeTheme.textMuted)
            }
            .disabled(!document.isModified)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(JadeTheme.bgDeep)
    }

    private var wordCount: String {
        let words = document.content.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
        let lines = document.content.components(separatedBy: .newlines).count
        return "\(words) words, \(lines) lines"
    }
}
