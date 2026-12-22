import Foundation

nonisolated enum InlineRenderer {
  static func render(_ text: String) -> String {
    var html = ""
    html.reserveCapacity(text.utf8.count)
    append(Array(text)[...], to: &html)
    return html
  }

  private static func append(_ text: ArraySlice<Character>, to html: inout String) {
    var index = text.startIndex
    var nextLinkStart = index
    while index < text.endIndex {
      if index.isMultiple(of: 4096) && Task.isCancelled { return }
      let character = text[index]
      if character == "`", let close = text[(index + 1)...].firstIndex(of: "`") {
        html += "<code>"
        for literal in text[(index + 1)..<close] {
          MarkdownRenderer.appendEscaped(literal, to: &html)
        }
        html += "</code>"
        index = close + 1
        continue
      }
      if let (tag, width) = emphasis(in: text[index...]),
        let close = closingMarker(character, width: width, in: text[(index + width)...]),
        close > index + width
      {
        html += "<\(tag)>"
        append(text[(index + width)..<close], to: &html)
        html += "</\(tag)>"
        index = close + width
        continue
      }
      if character == "[", index >= nextLinkStart {
        // Open brackets before the same "](" share the same destination.
        if let separator = text[(index + 1)...].firstRange(of: ["]", "("]) {
          if let end = linkEnd(in: text[separator.upperBound...]) {
            let destination = String(text[separator.upperBound..<end])
              .trimmingCharacters(in: .whitespaces)
            let safe = isSafeDestination(destination)
            if safe { html += "<a href=\"\(MarkdownRenderer.escapeHTML(destination))\">" }
            append(text[(index + 1)..<separator.lowerBound], to: &html)
            if safe { html += "</a>" }
            index = end + 1
            continue
          }
          nextLinkStart = separator.upperBound
        } else {
          nextLinkStart = text.endIndex
        }
      }
      MarkdownRenderer.appendEscaped(character, to: &html)
      index += 1
    }
  }

  private static func emphasis(in text: ArraySlice<Character>) -> (tag: String, width: Int)? {
    switch text.first {
    case "*": text.dropFirst().first == "*" ? ("strong", 2) : ("em", 1)
    case "_" where text.dropFirst().first == "_": ("strong", 2)
    case "~" where text.dropFirst().first == "~": ("del", 2)
    default: nil
    }
  }

  private static func closingMarker(
    _ marker: Character, width: Int, in text: ArraySlice<Character>
  ) -> Int? {
    for index in text.indices where text[index] == marker {
      if width == 1 || (index + 1 < text.endIndex && text[index + 1] == marker) { return index }
    }
    return nil
  }

  private static func linkEnd(in text: ArraySlice<Character>) -> Int? {
    var depth = 1
    for index in text.indices {
      if text[index] == "(" { depth += 1 }
      if text[index] == ")" {
        depth -= 1
        if depth == 0 { return index }
      }
    }
    return nil
  }

  private static func isSafeDestination(_ destination: String) -> Bool {
    guard let colon = destination.firstIndex(of: ":") else { return true }
    let scheme = destination[..<colon].lowercased()
    return ["http", "https", "mailto", "snippetslab"].contains(scheme)
  }
}
