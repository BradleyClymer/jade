import UIKit

struct MarkdownSyntax {
    struct Rule {
        let pattern: NSRegularExpression
        let attributes: [NSAttributedString.Key: Any]
        let fullMatch: Bool

        init(_ regex: String, _ attrs: [NSAttributedString.Key: Any], fullMatch: Bool = false) {
            self.pattern = try! NSRegularExpression(pattern: regex, options: [.anchorsMatchLines])
            self.attributes = attrs
            self.fullMatch = fullMatch
        }
    }

    static func rules(font: UIFont) -> [Rule] {
        let headingFont = UIFont.monospacedSystemFont(ofSize: font.pointSize * 1.1, weight: .bold)
        let boldFont = UIFont.monospacedSystemFont(ofSize: font.pointSize, weight: .bold)
        let italicDesc = font.fontDescriptor.withSymbolicTraits(.traitItalic) ?? font.fontDescriptor
        let italicFont = UIFont(descriptor: italicDesc, size: font.pointSize)

        let hColor = UIColor(JadeTheme.heading)
        let bColor = UIColor(JadeTheme.bold)
        let iColor = UIColor(JadeTheme.italic)
        let cColor = UIColor(JadeTheme.code)
        let lColor = UIColor(JadeTheme.link)
        let qColor = UIColor(JadeTheme.blockquote)
        let muted = UIColor(JadeTheme.textMuted)

        return [
            Rule(#"^#{1,6}\s+.*$"#, [.foregroundColor: hColor, .font: headingFont]),
            Rule(#"\*\*\*(.+?)\*\*\*"#, [.foregroundColor: bColor, .font: boldFont]),
            Rule(#"\*\*(.+?)\*\*"#, [.foregroundColor: bColor, .font: boldFont]),
            Rule(#"__(.+?)__"#, [.foregroundColor: bColor, .font: boldFont]),
            Rule(#"(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)"#, [.foregroundColor: iColor, .font: italicFont]),
            Rule(#"(?<!_)_(?!_)(.+?)(?<!_)_(?!_)"#, [.foregroundColor: iColor, .font: italicFont]),
            Rule(#"```.+?```"#, [.foregroundColor: cColor], fullMatch: true),
            Rule(#"`[^`]+`"#, [.foregroundColor: cColor, .backgroundColor: UIColor(JadeTheme.bgSurface)]),
            Rule(#"\[([^\]]+)\]\([^\)]+\)"#, [.foregroundColor: lColor]),
            Rule(#"^>\s+.*$"#, [.foregroundColor: qColor]),
            Rule(#"^(\s*[-*+]\s)"#, [.foregroundColor: muted]),
            Rule(#"^(\s*\d+\.\s)"#, [.foregroundColor: muted]),
            Rule(#"^---+$"#, [.foregroundColor: muted]),
        ]
    }

    static func highlight(_ text: String, font: UIFont) -> NSAttributedString {
        let baseAttrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor(JadeTheme.textPrimary),
        ]
        let attributed = NSMutableAttributedString(string: text, attributes: baseAttrs)
        let fullRange = NSRange(location: 0, length: attributed.length)

        for rule in rules(font: font) {
            rule.pattern.enumerateMatches(in: text, range: fullRange) { match, _, _ in
                guard let match else { return }
                let range = rule.fullMatch ? match.range : match.range
                attributed.addAttributes(rule.attributes, range: range)
            }
        }

        return attributed
    }
}
