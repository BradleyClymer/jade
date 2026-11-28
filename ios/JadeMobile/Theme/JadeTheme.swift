import SwiftUI

enum JadeTheme {
    static let bgDeep = Color(red: 0.05, green: 0.10, blue: 0.05)
    static let bgMain = Color(red: 0.075, green: 0.12, blue: 0.075)
    static let bgSurface = Color(red: 0.10, green: 0.18, blue: 0.10)
    static let bgElevated = Color(red: 0.13, green: 0.21, blue: 0.13)
    static let bgHover = Color(red: 0.16, green: 0.26, blue: 0.16)

    static let border = Color(red: 0.16, green: 0.26, blue: 0.16)

    static let textPrimary = Color(red: 0.83, green: 0.91, blue: 0.83)
    static let textSecondary = Color(red: 0.56, green: 0.67, blue: 0.56)
    static let textMuted = Color(red: 0.35, green: 0.48, blue: 0.35)
    static let accent = Color(red: 0.48, green: 0.80, blue: 0.48)

    static let heading = Color(red: 0.60, green: 0.90, blue: 0.60)
    static let bold = Color(red: 0.90, green: 0.85, blue: 0.65)
    static let italic = Color(red: 0.70, green: 0.80, blue: 0.95)
    static let code = Color(red: 0.85, green: 0.65, blue: 0.55)
    static let link = Color(red: 0.55, green: 0.75, blue: 0.95)
    static let blockquote = Color(red: 0.60, green: 0.70, blue: 0.60)

    static let monoFont = Font.system(.body, design: .monospaced)
    static let editorFont = Font.system(size: 15, design: .monospaced)

    static let editorUIFont: UIFont = {
        UIFont.monospacedSystemFont(ofSize: 15, weight: .regular)
    }()

    static let previewCSS = """
    :root {
        --bg: #131f13;
        --text: #d4e8d4;
        --muted: #5a7a5a;
        --accent: #7acc7a;
        --heading: #99e699;
        --code-bg: #1a2e1a;
        --border: #2a4229;
        --link: #8cbfe8;
    }
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body {
        background: var(--bg);
        color: var(--text);
        font-family: -apple-system, system-ui, sans-serif;
        font-size: 16px;
        line-height: 1.65;
        padding: 16px;
        -webkit-text-size-adjust: 100%;
    }
    h1, h2, h3, h4, h5, h6 {
        color: var(--heading);
        margin: 1.2em 0 0.5em;
        line-height: 1.3;
    }
    h1 { font-size: 1.6em; border-bottom: 1px solid var(--border); padding-bottom: 0.3em; }
    h2 { font-size: 1.35em; }
    h3 { font-size: 1.15em; }
    p { margin: 0.6em 0; }
    a { color: var(--link); text-decoration: none; }
    code {
        font-family: ui-monospace, "SF Mono", Menlo, monospace;
        font-size: 0.9em;
        background: var(--code-bg);
        padding: 0.15em 0.4em;
        border-radius: 4px;
    }
    pre {
        background: var(--code-bg);
        padding: 12px;
        border-radius: 6px;
        overflow-x: auto;
        margin: 0.8em 0;
        border: 1px solid var(--border);
    }
    pre code { background: none; padding: 0; font-size: 0.85em; }
    blockquote {
        border-left: 3px solid var(--accent);
        padding-left: 12px;
        color: var(--muted);
        margin: 0.8em 0;
    }
    ul, ol { padding-left: 1.5em; margin: 0.6em 0; }
    li { margin: 0.25em 0; }
    hr { border: none; border-top: 1px solid var(--border); margin: 1.5em 0; }
    table { border-collapse: collapse; width: 100%; margin: 0.8em 0; }
    th, td {
        border: 1px solid var(--border);
        padding: 6px 10px;
        text-align: left;
    }
    th { background: var(--code-bg); font-weight: 600; }
    img { max-width: 100%; border-radius: 4px; }
    """
}
