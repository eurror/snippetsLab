import Foundation

nonisolated struct SnippetSearch: Sendable {
  private var remaining: [String]

  init(query: String) {
    remaining = query.split(whereSeparator: \.isWhitespace)
      .map { SnippetSearch.normalized(String($0)) }
  }

  var isEmpty: Bool { remaining.isEmpty }

  mutating func consume(_ field: String) -> Bool {
    guard !isEmpty, !field.isEmpty else { return isEmpty }
    if field.utf8.allSatisfy({ $0 < 0x80 }) {
      let text = field.lowercased()
      remaining.removeAll { text.range(of: $0, options: .literal) != nil }
    } else {
      let text = Self.normalized(field)
      remaining.removeAll { text.contains($0) }
    }
    return isEmpty
  }

  private static func normalized(_ text: String) -> String {
    return text.folding(
      options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
  }
}
