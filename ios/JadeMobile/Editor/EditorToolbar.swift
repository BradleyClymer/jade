import UIKit

final class EditorToolbar: UIView {
    private weak var textView: UITextView?

    init(textView: UITextView) {
        self.textView = textView
        super.init(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 44))
        autoresizingMask = .flexibleWidth
        backgroundColor = UIColor(JadeTheme.bgDeep)
        setupButtons()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupButtons() {
        let scroll = UIScrollView()
        scroll.showsHorizontalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -8),
            stack.heightAnchor.constraint(equalTo: scroll.heightAnchor),
        ])

        let items: [(String, String, Selector)] = [
            ("bold", "B", #selector(insertBold)),
            ("italic", "I", #selector(insertItalic)),
            ("heading", "H", #selector(insertHeading)),
            ("list.bullet", "UL", #selector(insertList)),
            ("list.number", "OL", #selector(insertOrderedList)),
            ("chevron.right", ">", #selector(insertBlockquote)),
            ("curlybraces", "`", #selector(insertCode)),
            ("link", "[]", #selector(insertLink)),
            ("photo", "IMG", #selector(insertImage)),
            ("tablecells", "TBL", #selector(insertTable)),
            ("minus", "---", #selector(insertRule)),
            ("keyboard.chevron.compact.down", "KB", #selector(dismissKeyboard)),
        ]

        for (icon, _, action) in items {
            let btn = UIButton(type: .system)
            btn.setImage(UIImage(systemName: icon), for: .normal)
            btn.tintColor = UIColor(JadeTheme.textSecondary)
            btn.addTarget(self, action: action, for: .touchUpInside)
            btn.widthAnchor.constraint(equalToConstant: 40).isActive = true
            stack.addArrangedSubview(btn)
        }
    }

    private func wrap(_ prefix: String, _ suffix: String) {
        guard let tv = textView else { return }
        let range = tv.selectedRange
        let selected = (tv.text as NSString).substring(with: range)
        let replacement = prefix + (selected.isEmpty ? "text" : selected) + suffix
        tv.textStorage.replaceCharacters(in: range, with: replacement)
        tv.selectedRange = NSRange(location: range.location + prefix.count, length: selected.isEmpty ? 4 : selected.count)
    }

    private func linePrefix(_ prefix: String) {
        guard let tv = textView else { return }
        let range = tv.selectedRange
        let text = tv.text as NSString
        let lineRange = text.lineRange(for: range)
        let line = text.substring(with: lineRange)
        let replacement = prefix + line
        tv.textStorage.replaceCharacters(in: lineRange, with: replacement)
        tv.selectedRange = NSRange(location: lineRange.location + prefix.count, length: 0)
    }

    @objc private func insertBold() { wrap("**", "**") }
    @objc private func insertItalic() { wrap("*", "*") }
    @objc private func insertHeading() { linePrefix("## ") }
    @objc private func insertList() { linePrefix("- ") }
    @objc private func insertOrderedList() { linePrefix("1. ") }
    @objc private func insertBlockquote() { linePrefix("> ") }
    @objc private func insertCode() { wrap("`", "`") }
    @objc private func insertLink() { wrap("[", "](url)") }
    @objc private func insertImage() { wrap("![", "](url)") }

    @objc private func insertTable() {
        guard let tv = textView else { return }
        let table = "\n| Column 1 | Column 2 |\n| -------- | -------- |\n| Cell     | Cell     |\n"
        let range = tv.selectedRange
        tv.textStorage.replaceCharacters(in: range, with: table)
        tv.selectedRange = NSRange(location: range.location + table.count, length: 0)
    }

    @objc private func insertRule() {
        guard let tv = textView else { return }
        let range = tv.selectedRange
        tv.textStorage.replaceCharacters(in: range, with: "\n---\n")
        tv.selectedRange = NSRange(location: range.location + 5, length: 0)
    }

    @objc private func dismissKeyboard() {
        textView?.resignFirstResponder()
    }
}
