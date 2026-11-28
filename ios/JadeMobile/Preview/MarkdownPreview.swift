import SwiftUI
import WebKit

struct MarkdownPreview: UIViewRepresentable {
    let markdown: String

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = false
        wv.backgroundColor = UIColor(JadeTheme.bgMain)
        wv.scrollView.backgroundColor = UIColor(JadeTheme.bgMain)
        wv.scrollView.indicatorStyle = .white
        context.coordinator.webView = wv
        context.coordinator.loadBase(wv)
        return wv
    }

    func updateUIView(_ wv: WKWebView, context: Context) {
        context.coordinator.update(markdown)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        weak var webView: WKWebView?
        private var ready = false
        private var pending: String?

        func loadBase(_ wv: WKWebView) {
            let html = """
            <!DOCTYPE html>
            <html>
            <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
            <style>\(JadeTheme.previewCSS)</style>
            <script>
            // Minimal markdown-to-HTML (covers common cases; full parser can be bundled later)
            function renderMd(src) {
                let html = src;
                // fenced code blocks
                html = html.replace(/```(\\w*)\\n([\\s\\S]*?)```/g, '<pre><code class="language-$1">$2</code></pre>');
                // inline code
                html = html.replace(/`([^`]+)`/g, '<code>$1</code>');
                // headings
                html = html.replace(/^######\\s+(.*)$/gm, '<h6>$1</h6>');
                html = html.replace(/^#####\\s+(.*)$/gm, '<h5>$1</h5>');
                html = html.replace(/^####\\s+(.*)$/gm, '<h4>$1</h4>');
                html = html.replace(/^###\\s+(.*)$/gm, '<h3>$1</h3>');
                html = html.replace(/^##\\s+(.*)$/gm, '<h2>$1</h2>');
                html = html.replace(/^#\\s+(.*)$/gm, '<h1>$1</h1>');
                // bold + italic
                html = html.replace(/\\*\\*\\*(.+?)\\*\\*\\*/g, '<strong><em>$1</em></strong>');
                html = html.replace(/\\*\\*(.+?)\\*\\*/g, '<strong>$1</strong>');
                html = html.replace(/\\*(.+?)\\*/g, '<em>$1</em>');
                // links and images
                html = html.replace(/!\\[([^\\]]*)\\]\\(([^)]+)\\)/g, '<img src="$2" alt="$1">');
                html = html.replace(/\\[([^\\]]*)\\]\\(([^)]+)\\)/g, '<a href="$2">$1</a>');
                // blockquotes
                html = html.replace(/^>\\s+(.*)$/gm, '<blockquote><p>$1</p></blockquote>');
                // horizontal rules
                html = html.replace(/^---+$/gm, '<hr>');
                // unordered lists
                html = html.replace(/^\\s*[-*+]\\s+(.*)$/gm, '<li>$1</li>');
                // ordered lists
                html = html.replace(/^\\s*\\d+\\.\\s+(.*)$/gm, '<li>$1</li>');
                // paragraphs (double newline)
                html = html.replace(/\\n\\n(?!<)/g, '</p><p>');
                html = '<p>' + html + '</p>';
                html = html.replace(/<p><\\/p>/g, '');
                html = html.replace(/<p>(<h[1-6])/g, '$1');
                html = html.replace(/(<\\/h[1-6]>)<\\/p>/g, '$1');
                html = html.replace(/<p>(<pre)/g, '$1');
                html = html.replace(/(<\\/pre>)<\\/p>/g, '$1');
                html = html.replace(/<p>(<blockquote)/g, '$1');
                html = html.replace(/(<\\/blockquote>)<\\/p>/g, '$1');
                html = html.replace(/<p>(<hr)/g, '$1');
                html = html.replace(/<p>(<li)/g, '$1');
                html = html.replace(/(<\\/li>)<\\/p>/g, '$1');
                return html;
            }
            function update(md) {
                document.getElementById('content').innerHTML = renderMd(md);
            }
            </script>
            </head>
            <body><div id="content"></div></body>
            </html>
            """
            wv.navigationDelegate = self
            wv.loadHTMLString(html, baseURL: nil)
        }

        func update(_ markdown: String) {
            guard ready else { pending = markdown; return }
            let escaped = markdown
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "`", with: "\\`")
                .replacingOccurrences(of: "${", with: "\\${")
            webView?.evaluateJavaScript("update(`\(escaped)`)")
        }
    }
}

extension MarkdownPreview.Coordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        if let md = pending {
            pending = nil
            update(md)
        }
    }
}
