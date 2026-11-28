import SwiftUI
import UniformTypeIdentifiers

struct DocumentBrowserView: View {
    @EnvironmentObject var store: DocumentStore
    @Environment(\.dismiss) var dismiss
    @State private var showFilePicker = false

    var body: some View {
        NavigationStack {
            List {
                Section("Open") {
                    Button(action: { showFilePicker = true }) {
                        Label("Browse Files...", systemImage: "folder")
                    }
                    .tint(JadeTheme.accent)
                }

                if !store.recentURLs.isEmpty {
                    Section("Recent") {
                        ForEach(store.recentURLs, id: \.self) { url in
                            Button(action: {
                                store.open(url: url)
                                dismiss()
                            }) {
                                Label(url.lastPathComponent, systemImage: "doc.text")
                            }
                            .tint(JadeTheme.textPrimary)
                        }
                    }
                }

                if !store.documents.isEmpty {
                    Section("Open Documents") {
                        ForEach(store.documents) { doc in
                            Button(action: {
                                store.activeDocument = doc
                                dismiss()
                            }) {
                                HStack {
                                    Label(doc.name, systemImage: "doc.text")
                                    Spacer()
                                    if doc.isModified {
                                        Circle()
                                            .fill(JadeTheme.accent)
                                            .frame(width: 6, height: 6)
                                    }
                                    if doc.id == store.activeDocument?.id {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(JadeTheme.accent)
                                    }
                                }
                            }
                            .tint(JadeTheme.textPrimary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(JadeTheme.bgMain)
            .navigationTitle("Documents")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(JadeTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                        .tint(JadeTheme.accent)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: {
                        store.newDocument()
                        dismiss()
                    }) {
                        Image(systemName: "plus")
                    }
                    .tint(JadeTheme.accent)
                }
            }
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.markdown, .plainText],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                store.open(url: url)
                dismiss()
            }
        }
    }
}
