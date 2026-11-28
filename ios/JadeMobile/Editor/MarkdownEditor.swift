import SwiftUI
import UIKit

struct MarkdownEditor: UIViewRepresentable {
    @Binding var text: String
    var onEdit: (() -> Void)?

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.delegate = context.coordinator
        tv.backgroundColor = UIColor(JadeTheme.bgMain)
        tv.textColor = UIColor(JadeTheme.textPrimary)
        tv.font = JadeTheme.editorUIFont
        tv.autocapitalizationType = .none
        tv.autocorrectionType = .no
        tv.smartDashesType = .no
        tv.smartQuotesType = .no
        tv.smartInsertDeleteType = .no
        tv.keyboardAppearance = .dark
        tv.indicatorStyle = .white
        tv.textContainerInset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)
        tv.alwaysBounceVertical = true
        tv.keyboardDismissMode = .interactive
        tv.tintColor = UIColor(JadeTheme.accent)

        let toolbar = EditorToolbar(textView: tv)
        tv.inputAccessoryView = toolbar

        context.coordinator.applyHighlighting(tv)
        return tv
    }

    func updateUIView(_ tv: UITextView, context: Context) {
        if tv.text != text {
            let selectedRange = tv.selectedRange
            tv.text = text
            context.coordinator.applyHighlighting(tv)
            if selectedRange.location <= tv.text.count {
                tv.selectedRange = selectedRange
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        let parent: MarkdownEditor
        private var debounce: DispatchWorkItem?

        init(_ parent: MarkdownEditor) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
            parent.onEdit?()
            debounce?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.applyHighlighting(textView)
            }
            debounce = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
        }

        func applyHighlighting(_ textView: UITextView) {
            let selectedRange = textView.selectedRange
            let scroll = textView.contentOffset
            textView.textStorage.beginEditing()
            let highlighted = MarkdownSyntax.highlight(textView.text, font: JadeTheme.editorUIFont)
            textView.textStorage.setAttributedString(highlighted)
            textView.textStorage.endEditing()
            if selectedRange.location <= textView.text.count {
                textView.selectedRange = selectedRange
            }
            textView.setContentOffset(scroll, animated: false)
        }
    }
}
