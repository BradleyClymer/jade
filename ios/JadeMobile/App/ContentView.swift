import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: DocumentStore
    @State private var showBrowser = false

    var body: some View {
        NavigationStack {
            Group {
                if let doc = store.activeDocument {
                    EditorContainer(document: doc)
                } else {
                    welcomeView
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { showBrowser = true }) {
                        Image(systemName: "folder")
                    }
                    .tint(JadeTheme.accent)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if store.activeDocument != nil {
                        Menu {
                            Button("New Document", systemImage: "plus") {
                                store.newDocument()
                            }
                            Divider()
                            Button("Open...", systemImage: "folder") {
                                showBrowser = true
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .tint(JadeTheme.accent)
                    }
                }
            }
            .navigationTitle(store.activeDocument?.name ?? "Jade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(JadeTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .sheet(isPresented: $showBrowser) {
            DocumentBrowserView()
                .environmentObject(store)
        }
        .onAppear {
            if store.activeDocument == nil {
                store.newDocument()
            }
        }
    }

    private var welcomeView: some View {
        VStack(spacing: 20) {
            Image(systemName: "leaf")
                .font(.system(size: 64))
                .foregroundStyle(JadeTheme.accent)
            Text("Jade")
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(JadeTheme.textPrimary)
            Text("No vaults. No bloat. Just Markdown.")
                .font(.subheadline)
                .foregroundStyle(JadeTheme.textMuted)
            Button("New Document") {
                store.newDocument()
            }
            .buttonStyle(.borderedProminent)
            .tint(JadeTheme.accent)
            Button("Open File...") {
                showBrowser = true
            }
            .tint(JadeTheme.accent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(JadeTheme.bgMain)
    }
}
