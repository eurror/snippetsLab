import SwiftUI
import UIKit

struct CodeEditor: UIViewRepresentable {
    @Binding var text: String
    let language: CodeLanguage
    let isEditable: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.font = Coordinator.editorFont
        textView.autocorrectionType = .no
        textView.autocapitalizationType = .none
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.smartInsertDeleteType = .no
        textView.spellCheckingType = .no
        textView.keyboardDismissMode = .interactive
        textView.alwaysBounceVertical = true
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        textView.backgroundColor = .systemBackground
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        context.coordinator.text = $text
        textView.isEditable = isEditable
        let languageChanged = context.coordinator.language != language
        context.coordinator.language = language
        if textView.text != text {
            textView.text = text
            context.coordinator.applyHighlighting(to: textView)
        } else if languageChanged {
            context.coordinator.applyHighlighting(to: textView)
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        static let editorFont = UIFont.monospacedSystemFont(ofSize: 14, weight: .regular)

        var text: Binding<String>
        var language: CodeLanguage?

        init(text: Binding<String>) {
            self.text = text
        }

        func textViewDidChange(_ textView: UITextView) {
            text.wrappedValue = textView.text
            applyHighlighting(to: textView)
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText replacement: String) -> Bool {
            guard replacement == "\n" else { return true }
            let currentLine = (textView.text as NSString).lineRange(for: NSRange(location: range.location, length: 0))
            let lineText = (textView.text as NSString).substring(with: currentLine)
            let indentation = String(lineText.prefix { $0 == " " || $0 == "\t" })
            guard !indentation.isEmpty else { return true }
            textView.replace(textView.textRange(from: range) ?? UITextRange(), withText: "\n" + indentation)
            return false
        }

        func applyHighlighting(to textView: UITextView) {
            let storage = textView.textStorage
            let fullRange = NSRange(location: 0, length: storage.length)
            storage.beginEditing()
            storage.setAttributes([.font: Self.editorFont, .foregroundColor: UIColor.label], range: fullRange)
            for token in SyntaxHighlighter.tokens(in: storage.string, language: language ?? .plainText) {
                storage.addAttribute(.foregroundColor, value: Self.color(for: token.kind), range: token.range)
            }
            storage.endEditing()
            textView.typingAttributes = [.font: Self.editorFont, .foregroundColor: UIColor.label]
        }

        private static func color(for kind: SyntaxToken.Kind) -> UIColor {
            switch kind {
            case .keyword: .systemPink
            case .string: .systemRed
            case .comment: .systemGray
            case .number: .systemIndigo
            }
        }
    }
}

private extension UITextView {
    func textRange(from range: NSRange) -> UITextRange? {
        guard let start = position(from: beginningOfDocument, offset: range.location),
              let end = position(from: start, offset: range.length) else { return nil }
        return textRange(from: start, to: end)
    }
}
