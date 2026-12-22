import SwiftUI
import UIKit

struct CodeEditor: UIViewRepresentable {
  @Binding var text: String
  let language: CodeLanguage
  let isEditable: Bool

  func makeCoordinator() -> Coordinator {
    Coordinator(text: $text, language: language)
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
    if textView.isEditable != isEditable { textView.isEditable = isEditable }
    context.coordinator.update(textView, text: $text, language: language)
  }

  final class Coordinator: NSObject, UITextViewDelegate {
    static let editorFont = UIFont.monospacedSystemFont(ofSize: 14, weight: .regular)

    private var text: Binding<String>
    private var language: CodeLanguage
    private let highlighting = LatestTask<String>()
    private var hasHighlighting = false
    private var isComposing = false

    init(text: Binding<String>, language: CodeLanguage) {
      self.text = text
      self.language = language
    }

    func update(_ textView: UITextView, text: Binding<String>, language: CodeLanguage) {
      self.text = text
      self.language = language
      guard textView.markedTextRange == nil, !isComposing else {
        highlighting.cancel()
        return
      }
      let source = text.wrappedValue
      // Canonically equivalent strings can still have different UTF-16 token offsets.
      if !textView.textStorage.string.utf8.elementsEqual(source.utf8) {
        highlighting.cancel()
        textView.text = source
      }
      highlight(source, in: textView)
    }

    func textViewDidChange(_ textView: UITextView) {
      highlighting.cancel()
      isComposing = textView.markedTextRange != nil
      guard !isComposing else { return }
      let source = textView.textStorage.string
      text.wrappedValue = source
      highlight(source, in: textView, delay: .milliseconds(75))
    }

    func textViewDidChangeSelection(_ textView: UITextView) {
      if isComposing && textView.markedTextRange == nil { textViewDidChange(textView) }
    }

    func textViewDidEndEditing(_ textView: UITextView) {
      if isComposing { textViewDidChange(textView) }
    }

    func textView(
      _ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText replacement: String
    ) -> Bool {
      guard replacement == "\n", textView.markedTextRange == nil,
        let textRange = textView.textRange(from: range)
      else { return true }
      let source = textView.text as NSString
      let indentation = CodeIndentation.prefix(in: source, at: range.location)
      guard !indentation.isEmpty else { return true }
      textView.replace(textRange, withText: "\n" + indentation)
      return false
    }

    private func highlight(_ source: String, in textView: UITextView, delay: Duration = .zero) {
      guard let highlighter = SyntaxHighlighter(language: language) else {
        highlighting.cancel()
        if hasHighlighting { applyHighlighting([], to: textView) }
        return
      }
      highlighting.run(for: language.id, delay: delay) {
        await highlighter.editorTokens(in: source)
      } apply: { [weak self, weak textView] tokens in
        guard let self, let textView else { return }
        guard textView.markedTextRange == nil,
          textView.textStorage.string.utf8.elementsEqual(source.utf8)
        else {
          self.highlighting.cancel()
          return
        }
        self.applyHighlighting(tokens, to: textView)
      }
    }

    private func applyHighlighting(_ tokens: [SyntaxToken], to textView: UITextView) {
      hasHighlighting = !tokens.isEmpty
      let storage = textView.textStorage
      let fullRange = NSRange(location: 0, length: storage.length)
      storage.beginEditing()
      storage.setAttributes(
        [.font: Self.editorFont, .foregroundColor: UIColor.label], range: fullRange)
      for token in tokens
      where token.range.location >= 0 && token.range.length >= 0
        && token.range.location <= storage.length
        && token.range.length <= storage.length - token.range.location
      {
        storage.addAttribute(
          .foregroundColor, value: Self.color(for: token.kind), range: token.range)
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

extension UITextView {
  fileprivate func textRange(from range: NSRange) -> UITextRange? {
    let length = textStorage.length
    guard range.location >= 0, range.length >= 0,
      range.location <= length, range.length <= length - range.location
    else { return nil }
    guard let start = position(from: beginningOfDocument, offset: range.location),
      let end = position(from: start, offset: range.length)
    else { return nil }
    return textRange(from: start, to: end)
  }
}
