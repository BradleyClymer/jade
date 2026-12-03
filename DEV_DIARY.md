# Jade Development Diary

## 2026-12-02 -- Mermaid palette (v0.3.2)

### Done

- **Mermaid colors**: muted color per node shape (sage rectangles, teal circles, ochre polygons, slate cylinders and flags), dashed subgraphs, softer edges. Colors are CSS variables per theme, so diagrams follow a theme switch without re-rendering; `classDef` and `style` colors are left alone.
- **Fix**: an empty code block rendered above every Mermaid diagram. markdown-it passes highlighter output that starts with `<pre>` through as-is, so the closing-tag workaround was not needed.
- **Demo**: `assets/demo.md` gained a "Side Fumbling Prevention Loop" diagram; the README screenshot shows it.

### Learned

- Mermaid writes its colors into an id-scoped `<style>` inside each SVG, so page CSS needs `!important` to win. Default nodes carry the class `default`, which is how classDef nodes are told apart.

## 2026-12-02 -- Faster file open, one-line math fix

### Done

- **Phased startup**: the main process reads the command-line file while the window loads; `renderer/boot.js` paints it as plain text with a "Rendering..." spinner on the first frame, then loads the editor bundle, which takes over the text and renders the preview. Raw text appears at about 0.8 s after launch (was 2.4 s, 4.4 s cold).
- **Split bundle**: esbuild now emits minified ES modules with code splitting. Entry chunk 714 KB (was one 10.9 MB unminified IIFE). Mermaid, the Yjs/WebRTC collab stack and CodeMirror language grammars load on first use.
- **Preview after paint**: `renderPreviewAfterPaint()` renders on the next task after a frame; `openFile` no longer renders twice.
- **Session restore**: saved tabs are read in parallel and added without editor state or preview; each loads when switched to. The command-line file stays the active tab (it used to end up behind the previously active tab).
- **Git hash**: `git rev-parse` runs when About opens, not at every launch.
- **Fixes**: one-line `$$...$$` math blocks (they swallowed text up to the next `$$` line); `diskContent` was never set for a file opened into the blank starting tab, which could raise a false external-change alert.
- **Tests**: `test/lazy-load.js` (restore order, Mermaid, Python grammar, collab) and `test/math-block.js` added to `npm test`; `test/startup-timing.js` measures launch milestones.

### Learned

- A bare Electron window with an empty page takes 0.5-0.9 s to show on this machine, so that is the floor for any launch-time target.
- esbuild IIFE output inlines dynamic `import()` targets, so `@codemirror/language-data`'s lazy grammar loaders were all eager. ESM with `splitting: true` restores the laziness; ES modules load fine from `file://` and from inside `app.asar`.
- A script injected after `DOMContentLoaded` never sees that event, so the app bootstrap checks `document.readyState`.

### Next

- V8 code cache or a smaller entry chunk could bring CodeMirror ready (about 1.1-1.3 s) closer to the raw-text paint.

## 2026-11-28 -- iOS native app scaffold (CI-only)

### Done

- **iOS project**: `ios/` directory with SwiftUI app targeting iOS 17+. Uses XcodeGen (`project.yml`) to generate the Xcode project, so no `.xcodeproj` checked in.
- **Native markdown editor**: `UITextView` wrapper with regex-based syntax highlighting (headings, bold, italic, code, links, blockquotes, lists). Debounced re-highlighting on edit.
- **Formatting toolbar**: scrollable `inputAccessoryView` with SF Symbol buttons: bold, italic, heading, lists, blockquote, code, link, image, table, horizontal rule, dismiss keyboard.
- **Live preview**: WKWebView with the Jade green theme CSS and a lightweight JS markdown renderer. Updates on each keystroke via `evaluateJavaScript`.
- **Split view**: iPad gets a segmented control (Editor / Split / Preview). iPhone gets a toggle button between editor and preview.
- **Document management**: `DocumentStore` with file picker (`.fileImporter`), recent files (bookmark-based persistence), multi-document tabs, iCloud Documents entitlement.
- **Jade green theme**: all colors match the desktop app (bgDeep, bgMain, bgSurface, accent, etc).
- **CI workflow**: `.github/workflows/ios-build.yml` builds on `macos-15` runner via XcodeGen + `xcodebuild` for simulator, produces unsigned archive artifact.
- **Meld credit**: About dialog and README Acknowledgments updated (desktop, done in prior session).

### Architecture

- `ios/project.yml`: XcodeGen project definition. Generates `.xcodeproj` at build time.
- `ios/JadeMobile/App/`: `JadeApp.swift` (entry point), `ContentView.swift` (navigation + welcome).
- `ios/JadeMobile/Editor/`: `MarkdownEditor.swift` (UIViewRepresentable UITextView), `MarkdownSyntax.swift` (regex rules + NSAttributedString highlighting), `EditorToolbar.swift` (inputAccessoryView).
- `ios/JadeMobile/Preview/`: `MarkdownPreview.swift` (WKWebView with inline JS renderer).
- `ios/JadeMobile/Theme/`: `JadeTheme.swift` (colors, fonts, preview CSS).
- `ios/JadeMobile/Models/`: `Document.swift` (MarkdownDocument + UTType), `DocumentStore.swift` (file management + recents).
- `ios/JadeMobile/Views/`: `EditorContainer.swift` (split/toggle layout + status bar), `DocumentBrowserView.swift` (file picker sheet).

### Not yet

- Full markdown-it parser (currently a regex-based approximation in JS)
- Scroll sync between editor and preview
- Keyboard shortcuts (hardware keyboard support)
- Settings view (font size, theme variants)
- App icon (placeholder in asset catalog)
- TestFlight / App Store distribution (needs Apple Developer account + signing)

## 2026-11-24 -- Meld-style two-pane diff/compare

### Done

- **Compare Files**: Edit > Compare Files picks two files and opens the Meld-style diff window.
- **Compare Two Tabs**: Edit > Compare Two Tabs now opens in the same diff window (was an inline overlay).
- **Two-pane layout**: left/right panes with line numbers, monospace text, Jade green theme.
- **SVG center gutter**: Bezier curves connecting changed regions (the Meld signature look).
- **Word-level inline highlighting**: within changed lines, deleted words highlighted red, added green.
- **Change navigation**: prev/next buttons + Alt+Up/Alt+Down, with counter ("2/5").
- **Linked scroll**: both panes scroll together.
- **Merge mode preserved**: external-edit conflicts still show accept/reject gutter buttons.
- **Hatched pattern**: empty padding lines where one side has more lines than the other.

## 2026-11-19 -- External edit detection, merge window, layout fixes, collab fix (v0.3.0)

### Done

- **External edit detection**: `fs.watch` in main process tracks open files. When an outside agent (Claude, another editor) modifies a file on disk, the tab title pulses orange-to-white and a pulsing "Ext" indicator appears in the status bar.
- **Merge window**: clicking the Ext indicator opens a separate BrowserWindow with a side-by-side diff (session vs disk). Per-hunk accept/reject buttons, bulk "Accept all disk changes" and "Keep session content". Esc to close. Uses a greedy LCS hunk algorithm with context trimming. Falls back to full-file diff for files over 20K lines.
- **Watcher resilience**: handles EPERM from Windows atomic-save-by-rename (`fs.watch` error event + 200ms re-watch with retry). Own writes suppressed via `_suppressWatch` set so auto-save doesn't trigger false positives.
- **Status bar layout fix**: body uses flexbox (`flex-direction: column`), workspace uses `flex: 1` instead of brittle `calc(100vh - 92px)`. Status bar now reliably visible regardless of Windows title bar height.
- **Status bar toggle**: View > Toggle Status Bar hides/shows the status bar. Preference persisted in localStorage.
- **Minimap between panes**: minimap now sits as its own column between editor and preview (default) instead of overlaying editor text. View menu has "Minimap: Between Panes" / "Minimap: Overlay on Editor" radio items. Preference persisted.
- **Collab panel fix**: panel was invisible because it used `--bg-secondary` (undefined, resolved to transparent) and lacked `position: absolute` / `z-index`. Now uses `--bg-elevated` with `z-index: 10` and drop shadow.
- **Collab security notice**: orange-bordered warning in the collab panel: sessions use public signaling servers, room ID is the only access control, not for sensitive documents.
- **Git hash in About dialog**: shows commit hash after the version so the user can tell which build they're running.
- **Test suite**: `test/ext-edit.js` (11 assertions): indicator visibility, external change detection, accept-disk content replacement, keep-session preservation, flag lifecycle.

### Architecture

- `main.js`: `watch-file` / `unwatch-file` IPC handlers, `open-merge-window` handler (child BrowserWindow with `merge-preload.js`), `fileWatchers` Map, mtime-debounced `file-changed-on-disk` notifications with error-resilient `createWatcher()`.
- `merge-preload.js` + `renderer/merge-window.html`: standalone merge window with its own preload bridge. Communicates results back to the main window via `merge-result` IPC.
- `preload.js`: `watchFile`, `unwatchFile`, `onFileChangedOnDisk`, `openMergeWindow`, `onMergeResult`, `onToggleStatusBar`, `onSetMinimapMode` bridge additions.
- `renderer/app.js`: `Tab.diskContent` / `Tab.externalDiskContent` fields, `initFileWatch()` listener, `showMergeDialog()` sends data to merge window, `computeHunks()` LCS diff, `applyHunkDecisions()` pure-data merge, `toggleStatusBar()`, `setMinimapMode()` with layout recalc.
- `renderer/styles.css`: `@keyframes ext-edit-pulse` (orange-to-white over 2s), merge overlay styles, `status-bar-hidden` class, minimap `between` vs `overlay` modes, collab panel z-index + security notice.

### Learned

- `fs.watch` on Windows emits `'rename'` then `'error'` (EPERM) when a file is atomically saved (write-to-temp then rename). The error is an EventEmitter `'error'` event, not inside the callback -- without a handler it becomes an uncaught exception that crashes the app.
- CSS variables that are referenced but never defined in `:root` resolve to the `initial` value (usually `transparent` for `background`), not to a fallback. Several `--bg-secondary`, `--border-primary`, `--accent-primary` references in the codebase are ghosts from an older theme system and should be migrated to the actual theme variables (`--bg-elevated`, `--border`, `--text-accent`).

## 2026-11-02/03 -- P3-P4 feature sweep, CI/CD, history rewrite

### Done

- **CRDT collaborative editing** (P3 final item): Yjs Y.Doc + y-webrtc + y-codemirror.next. Room codes, remote cursors with colored name labels, collab panel (start/join/leave), toggled via CM6 Compartment. P2P via public signaling servers, zero server setup.
- **Multi-language file support**: rewrote `syncLanguageMode()` to use `LanguageDescription.matchFilename()` from `@codemirror/language-data` for 50+ languages with on-demand grammar loading. Preview pane shows syntax-highlighted source for code files.
- **P4 Notepad++ parity**: go-to-line (Ctrl+G), line bookmarks (Ctrl+F2/F2/Shift+F2), macro recording/playback (dedicated `macroCompartment`), line ending detection/toggle, encoding cycle, tab diff (side-by-side), session save/restore (localStorage, 30s interval + beforeunload).
- **CI/CD**: `.github/workflows/ci.yml` (lint, npm audit, build matrix for win/mac/linux) and `release.yml` (tag-triggered `electron-builder --publish always`).
- **Security**: CSP headers via `session.defaultSession.webRequest.onHeadersReceived`.
- **History rewrite**: `git filter-branch` stripped all `Claude-Session:` URLs from commit messages; force-pushed clean history.

### Learned

- `LanguageDescription` must be imported from `@codemirror/language`, not `@codemirror/language-data` (esbuild "no matching export" error).
- Macro recording needs its own CM6 Compartment; dispatching into `lintCompartment` would silently break linting.
- electron-builder `publish: { provider: "github" }` + `GH_TOKEN` env var is the standard path for GitHub Releases binaries.

### Next steps

- Tag `v0.2.0` and push to trigger the release workflow (the one remaining unchecked item).
- P1 LLM interaction panel is the last unchecked feature from the original roadmap.
- Test the CRDT collab with two actual Jade instances on different machines.
- Consider adding user-configurable signaling servers for CRDT (currently hardcoded public servers).

## 2026-10-29 09:17 EDT -- v0.1.0 initial build

### Done

- Electron 36.3.2 desktop shell with contextIsolation
- CodeMirror 6 editor: line numbers, syntax highlighting, fold gutters, bracket matching, auto-close, search/replace, line wrapping
- markdown-it preview with highlight.js (15+ languages)
- Split-pane layout (absolute-positioned, JS-managed) with draggable divider
- Dark green "jade" theme throughout (CSS custom properties)
- Tab management: new/close/switch, modified indicator, single-instance lock
- Scroll sync (proportional editor-to-preview) with lock/unlock toggle in status bar
- Formatting toolbar: bold, italic, strikethrough, H1-H3, bullet/numbered/task lists, link, image, inline code, code block, blockquote, HR, table
- Image drag-and-drop: image files insert `![name](path)` markdown; other files open as tabs
- Vim mode toggle in status bar (`@replit/codemirror-vim`)
- Export to PDF (File menu, renders preview HTML to PDF via Electron printToPDF)
- Export to LaTeX (File menu, markdown-to-tex converter: sections, lstlisting, textbf/textit, figures, itemize/enumerate)
- View modes: split / editor-only / preview-only (Ctrl+1/2/3, Ctrl+P cycles)
- Zoom in/out/reset
- Status bar: file path, cursor position, word count, encoding, scroll lock, vim toggle
- File associations for .md/.markdown in electron-builder config
- CLI file open: `jade myfile.md`
- Keyboard shortcuts: Ctrl+B bold, Ctrl+I italic, Ctrl+K link, Ctrl+Shift+K code, Ctrl+Shift+X strikethrough
- Recent files list (File > Open Recent, persisted in localStorage, up to 10 entries)
- Auto-save every 30s for files with a saved path
- KaTeX math rendering: `$inline$` and `$$block$$` LaTeX math in preview
- Mermaid diagram rendering in preview (dark jade theme)
- Cross-platform build targets: Win (NSIS + portable), Mac (DMG, x64+arm64), Linux (AppImage + deb)
- esbuild bundler for renderer (ES modules to IIFE)
- WYSIWYG preview editing: contentEditable on preview pane, HTML-to-markdown sync on blur/Escape
- Find/replace: Ctrl+F find, Ctrl+H replace (CM6 search panel with replace row)
- Word wrap toggle in status bar (Compartment-based runtime reconfigure)
- Theme selector: Jade (green), Dark, Light -- cycle in status bar or View menu, persisted in localStorage
- LaTeX export: proper list merging (consecutive items in one itemize/enumerate), table support (booktabs), math passthrough, blockquote merging, task list checkboxes, inline code/link/strikethrough handling
- LaTeX multi-file project export: splits document by H1 sections into separate .tex files + main.tex with preamble, TOC, and \input{} includes; auto-selects article vs report class
- PDF export: syntax-highlighted code blocks (highlight.js GitHub-light CSS in the PDF template)
- Markdown linting: toggleable lint gutter (missing heading space, consecutive blank lines, trailing whitespace); CM6 lint extension with Compartment toggle
- Custom CSS for preview: load user .css file via View menu, persisted in localStorage, applied as a `<style>` overlay
- Outline / document map panel: toggle via Ctrl+Shift+O or status bar, shows headings H1-H6 with indentation, highlights active section based on cursor, click to jump
- Image paste from clipboard: Ctrl+V pastes clipboard images, saves to `images/` subfolder with timestamp filename, inserts relative markdown link
- PDF page size selection: Letter/A4/Legal via File menu sub-menu, persisted in localStorage
- Minimap: canvas-based document overview in editor right margin, shows heading/code/text density, draggable viewport, click to navigate, toggle via View menu or status bar
- Snippets: Tab-triggered text expansions (built-in: date, time, todo, tbl, code, link, img, meta, etc.), user-editable via Edit > Snippets dialog, custom snippets persisted in localStorage
- Markdown table editor: visual grid dialog for creating/editing tables, Tab between cells, add/remove rows and columns, auto-formats aligned markdown table output; Edit > Table Editor or toolbar table button
- LaTeX editing with preview: open .tex files with full TeX syntax highlighting (codemirror-lang-latex), live preview renders sections/math/lists/code/formatting via KaTeX, inline math/textbf/textit/emph/href/cite/ref rendering, .tex file association
- Spell check: toggleable spell checker in status bar, 29K-word English dictionary, highlights unknown words as lint diagnostics, "Add to dictionary" action, custom dictionary persisted in localStorage, skips code blocks and headings
- Git integration: Git panel (Ctrl+G) shows branch, modified/staged/untracked files with status indicators, stage/unstage buttons per file, diff viewer with syntax-colored add/delete/hunk lines, commit with message input; Git menu with panel toggle and diff current file
- Plugin system: JS plugins in `~/.jade/plugins/` auto-loaded at startup. Plugin API: registerCommand, registerPreviewTransform, insertText, getContent, setContent, getSelection, getFilePath, showNotification. Plugins menu to reload and open folder.
- Multi-window: File > Move Tab to New Window opens the current tab's file in a separate Jade window
- Collaborative editing (CRDT): real-time peer-to-peer collaboration via Yjs + y-webrtc. Collab panel (Ctrl+Shift+C or status bar): start a session to get a room code, share it so others can join. Remote cursors with colored selections and name labels. Yjs UndoManager for collaborative undo/redo. WebRTC P2P sync through public signaling servers (no server setup needed). Username persisted in localStorage.
- Multi-language file support: open and edit 50+ programming languages with syntax highlighting. Auto-detects language from file extension via CodeMirror language-data (JS, TS, Python, Rust, Go, C/C++, Java, C#, Ruby, PHP, Swift, Kotlin, Scala, Haskell, Dart, Lua, Perl, R, PowerShell, Shell, SQL, HTML, CSS, SCSS, LESS, YAML, TOML, JSON, XML, Dockerfile, Makefile, GraphQL, Protobuf, and more). Preview pane shows syntax-highlighted source for code files. Status bar shows detected language. Open dialog organized by file category.
- Go to line (Ctrl+G): dialog to jump to a specific line number
- Line bookmarks: Ctrl+F2 toggles a bookmark on the current line, F2 jumps to next, Shift+F2 to previous. Bookmarked lines highlighted in the gutter.
- Line ending detection and toggle: auto-detects CRLF/LF/CR on file open, click the status bar indicator to toggle between LF and CRLF
- Session save/restore: reopens your last set of tabs on startup, auto-saves session state every 30s
- CI/CD: GitHub Actions workflows for CI (lint, audit, build on all platforms) and Release (tag-triggered, uploads binaries to GitHub Releases via electron-builder publish)
- Security: Content Security Policy headers on all windows, npm audit in CI
- Macro recording: Ctrl+Shift+R starts/stops recording editor changes, Ctrl+Shift+P replays the last macro. Status bar button pulses red during recording.
- Document comparison: Edit > Compare Two Tabs opens a side-by-side diff of any two open tabs with line-level change highlighting
- Character encoding selector: click the encoding indicator in the status bar to cycle through UTF-8, ASCII, Latin-1, UTF-16 LE

### Architecture

- `main.js` -- Electron main process, window management, IPC handlers, menus
- `preload.js` -- contextBridge API (`window.jade`)
- `renderer/app.js` -- JadeApp class, CodeMirror setup, markdown-it, toolbar, exports
- `renderer/index.html` -- shell: tab bar, toolbar, workspace (editor + divider + preview), status bar
- `renderer/styles.css` -- full theme, CodeMirror overrides, preview markdown styling
- `build.js` -- esbuild config
- `assets/icon.svg` -- jade gemstone icon
- `assets/icon.png` -- 512px PNG for electron-builder

### TODO

#### P0 -- usability blockers
- [x] Build Windows NSIS installer (91 MB) and portable exe (83 MB) -- 2026-10-29
- [x] Run the NSIS installer, confirm Start menu shortcut and .md file association -- 2026-10-30
- [x] Test the portable .exe with a real .md file -- 2026-10-30
- [x] Confirm .md double-click opens Jade (not Notepad/Obsidian) -- 2026-10-30

#### P1 -- near-term features
- [x] WYSIWYG editing in the preview pane (contentEditable + DOM-to-markdown sync) -- 2026-10-30
- [ ] LLM interaction panel (select text, send to LLM for rewrite/summarize/expand/ask)
- [x] Find/replace (Ctrl+F find, Ctrl+H replace via CM6 search panel) -- 2026-10-30
- [x] Recent files list (File menu) -- 2026-10-30
- [x] Auto-save / recovery -- 2026-10-30
- [x] Keyboard shortcuts for toolbar actions (Ctrl+B bold, Ctrl+I italic, etc.) -- 2026-10-30

#### P2 -- polish
- [x] LaTeX export: consecutive list items merged, table support (booktabs), math passthrough -- 2026-10-30
- [x] LaTeX export: multi-file project (File > Export as LaTeX Project) -- 2026-10-30
- [x] PDF export: syntax-highlighted code blocks -- 2026-10-30
- [x] PDF export: user-selectable page size / margins (Letter/A4/Legal via File menu + localStorage) -- 2026-10-30
- [x] Preview: mermaid diagram rendering -- 2026-10-30
- [x] Preview: math/KaTeX rendering -- 2026-10-30
- [x] Minimap (canvas-based document overview with viewport drag) -- 2026-10-30
- [x] Word wrap toggle -- 2026-10-30
- [x] Theme selector (jade green, dark, light) -- 2026-10-30
- [x] Custom CSS for preview (View > Custom Preview CSS) -- 2026-10-30
- [x] Markdown linting toggle in status bar -- 2026-10-30

#### P2.5 -- next up
- [x] LaTeX editing: .tex files with TeX syntax highlighting + KaTeX-rendered preview -- 2026-10-30
- [x] Minimap (canvas-based document overview) -- 2026-10-30
- [x] Spell check (29K-word dictionary, custom dict, skips code blocks) -- 2026-10-30
- [x] Snippets (Tab-triggered text expansions, user-editable) -- 2026-10-30

#### P3 -- stretch
- [x] Plugin system (JS plugins in ~/.jade/plugins/, API for commands/transforms) -- 2026-10-30
- [x] Git integration (diff view, stage/unstage, commit from editor) -- 2026-10-30
- [x] Multi-window support (move tab to new window) -- 2026-10-30
- [x] Collaborative editing (CRDT via Yjs + y-webrtc + y-codemirror.next) -- 2026-11-02

#### P4 -- Notepad++ parity
- [x] Multi-language file support (50+ languages, auto-detect, syntax-highlighted preview) -- 2026-11-02
- [x] Line bookmarks (Ctrl+F2 toggle, F2 next, Shift+F2 prev) -- 2026-11-02
- [x] Go to line (Ctrl+G) -- 2026-11-02
- [x] Line ending selector (CRLF/LF, auto-detect, status bar toggle) -- 2026-11-02
- [x] Session save/restore (reopen last set of tabs) -- 2026-11-02
- [x] CI/CD (GitHub Actions: lint/audit/build on push, tag-triggered release to GitHub Releases) -- 2026-11-02
- [x] Security hardening (CSP headers, npm audit gate) -- 2026-11-02
- [x] Macro recording and playback (Ctrl+Shift+R / Ctrl+Shift+P) -- 2026-11-02
- [x] Character encoding selector (UTF-8, ASCII, Latin-1, UTF-16 LE) -- 2026-11-02
- [x] Document comparison / diff two tabs -- 2026-11-02
- [x] Column/block selection mode (Alt+Shift+drag, already via CM6 rectangularSelection) -- 2026-11-02
- [x] Published binaries on GitHub Releases (tag v0.2.0) -- 2026-11-03
- [x] Markdown table editor (visual grid, tab between cells) -- 2026-10-30

#### P4.5 -- bug fixes
- [x] Sticky view mode: persists editor/preview/split across resize and restart -- 2026-11-16
- [x] Close last tab replaces with blank session instead of no-op -- 2026-11-16
- [x] Version single-sourced from package.json (app.getVersion()) -- 2026-11-06
- [x] Data loss on tab close: closing the active tab handed its document to the next tab (switchToTab saved editor state by index after closeTab had shifted the array), and auto-save then overwrote that tab's file. Editor state is now tied to the Tab object it belongs to (editorTab). Regression test: `npm test` (test/tab-close.js) -- 2026-11-18
- [x] Linux: force GTK3 (Electron 36 loads GTK4 at runtime while linking GTK3, aborting with "GTK 2/3 symbols detected") -- 2026-11-18

#### P5 -- future
- [ ] Faster preview rendering (incremental DOM patching via morphdom, viewport-only rendering, offload markdown-it to Web Worker)
- [ ] Multi-window sessions with configurable window titles (topic summary, filename, path -- figure out the UX)
- [x] Fix collab panel (z-index bug, missing theme variables, security notice) -- 2026-11-19
- [ ] Secured collaboration: private signaling server, application-layer encryption on CRDT updates, room passwords or invite tokens; the current WebRTC+public-signaling setup is functional but unsuitable for sensitive documents
- [ ] LLM interaction panel (select text, send to LLM for rewrite/summarize/expand/ask)
- [ ] CAC/smart card PDF signing (pkcs11js for PKCS#11 hardware access, node-signpdf for PDF signature containers; spike needed to validate Electron native addon compatibility)
- [ ] Visual signature placement on PDF (drag-to-place after spike proves out)
- [ ] Signature verification for incoming PDFs
- [x] External edit detection: watch open files for on-disk changes by outside agents (Claude, other editors); sinusoidally pulsing indicator while the condition is present so the user notices before losing work -- 2026-11-19
- [x] Meld-like diff interface for external edits: when an outside change is detected, open a side-by-side diff to accept/reject individual hunks, or offer simple "accept all disk changes" vs "keep unsaved session" choices -- 2026-11-19
- [ ] Scrollbar change markers: highlight changed regions in the scrollbar gutter with orange markers (like Spyder/VS Code), so the user can see at a glance where external edits land in a long document
- [ ] Merge dialog scroll-snap: clicking in one diff pane scrolls the other to align at the same hunk
- [ ] Full Meld-style diff/merge (inspired by GNOME Meld, credit to Kai Willadsen et al.): two- and three-way file comparison with live updates, change-block navigation and operations, text filtering to ignore irrelevant differences, three-way merge with conflict handling and base version display, folder comparison (missing/modified files, drill into file diff), and version control integration (git status, commit, push, `git mergetool` compatibility). Note: Meld itself is GPLv2+/Python/GTK -- this is a from-scratch implementation in JS/Electron, not a code port, so Jade stays MIT.
- [ ] Code signing certificate for Windows builds (eliminates SmartScreen "unverified publisher" warning; standard cert ~$70-200/yr, or Microsoft Trusted Signing ~$10/mo via Azure)

### Cross-platform notes

See README.md for build-from-source instructions. Key platform-specific behaviors:
- **Windows**: `process.argv` carries the file path on double-click; `requestSingleInstanceLock` prevents duplicates
- **macOS**: uses `app.on('open-file')` event instead of argv; needs code-signing for Gatekeeper
- **Linux**: .desktop file generated by electron-builder; MIME type registration for text/markdown
- File path separators: `path.join` handles this; image drag-drop normalizes to forward slashes
