import Foundation

nonisolated struct SyntaxToken: Equatable, Sendable {
  enum Kind: String, Sendable {
    case keyword
    case string
    case comment
    case number
  }

  let kind: Kind
  let range: NSRange
}

nonisolated struct SyntaxHighlighter: Sendable {
  private let grammar: SyntaxGrammar

  init?(language: CodeLanguage) {
    guard let grammar = SyntaxGrammar.grammar(forLanguageID: language.id) else { return nil }
    self.grammar = grammar
  }

  @concurrent
  func editorTokens(in text: String) async -> [SyntaxToken] {
    guard !Task.isCancelled else { return [] }
    return tokens(in: Array(text.utf16))
  }

  static func tokens(in text: String, language: CodeLanguage) -> [SyntaxToken] {
    SyntaxHighlighter(language: language)?.tokens(in: Array(text.utf16)) ?? []
  }

  func tokens(in units: [UInt16]) -> [SyntaxToken] {
    var scanner = Scanner(units: units, grammar: grammar)
    return scanner.scan()
  }
}

nonisolated private struct Scanner {
  let units: [UInt16]
  let grammar: SyntaxGrammar
  var position = 0
  var tokens: [SyntaxToken] = []

  mutating func scan() -> [SyntaxToken] {
    var checkpoint = 0
    while position < units.count {
      if position >= checkpoint {
        guard !Task.isCancelled else { return [] }
        checkpoint = position + 4096
      }
      let unit = units[position]
      if unit <= UTF16Unit.space {
        position += 1
      } else if isIdentifierStart(unit) {
        consumeIdentifier()
      } else if isDigit(unit) {
        consumeNumber()
      } else if let block = grammar.blockComment, matches(block.open) {
        consumeBlockComment(closingWith: block.close, openLength: block.open.count)
      } else if grammar.lineComments.contains(where: matches) {
        consumeLineComment()
      } else if grammar.stringQuotes.contains(unit) {
        consumeString(quote: unit)
      } else {
        position += 1
      }
    }
    return tokens
  }

  private func matches(_ marker: [UInt16]) -> Bool {
    guard position + marker.count <= units.count, units[position] == marker.first else {
      return false
    }
    if marker.count == 1 { return true }
    if marker.count == 2 { return units[position + 1] == marker[1] }
    return units[position..<position + marker.count].elementsEqual(marker)
  }

  private mutating func emit(_ kind: SyntaxToken.Kind, from start: Int) {
    tokens.append(
      SyntaxToken(kind: kind, range: NSRange(location: start, length: position - start)))
  }

  private mutating func consumeBlockComment(closingWith close: [UInt16], openLength: Int) {
    let start = position
    position += openLength
    while position < units.count && !matches(close) { position += 1 }
    position = min(position + close.count, units.count)
    emit(.comment, from: start)
  }

  private mutating func consumeLineComment() {
    let start = position
    while position < units.count && units[position] != UTF16Unit.newline { position += 1 }
    emit(.comment, from: start)
  }

  private mutating func consumeString(quote: UInt16) {
    let start = position
    position += 1
    let spansLines = quote == UTF16Unit.backtick
    while position < units.count {
      let unit = units[position]
      if unit == UTF16Unit.backslash {
        position = min(position + 2, units.count)
        continue
      }
      if unit == UTF16Unit.newline && !spansLines { break }
      position += 1
      if unit == quote { break }
    }
    emit(.string, from: start)
  }

  private mutating func consumeIdentifier() {
    let start = position
    while position < units.count && isIdentifierPart(units[position]) { position += 1 }
    if grammar.isKeyword(units[start..<position]) { emit(.keyword, from: start) }
  }

  private mutating func consumeNumber() {
    let start = position
    while position < units.count
      && (isIdentifierPart(units[position]) || units[position] == UTF16Unit.dot)
    {
      position += 1
    }
    emit(.number, from: start)
  }

  private func isDigit(_ unit: UInt16) -> Bool {
    (UTF16Unit.zero...UTF16Unit.nine).contains(unit)
  }

  private func isIdentifierStart(_ unit: UInt16) -> Bool {
    (UTF16Unit.lowercaseA...UTF16Unit.lowercaseZ).contains(unit)
      || (UTF16Unit.uppercaseA...UTF16Unit.uppercaseZ).contains(unit)
      || unit == UTF16Unit.underscore || unit > 0x7F
  }

  private func isIdentifierPart(_ unit: UInt16) -> Bool {
    isIdentifierStart(unit) || isDigit(unit)
  }
}

nonisolated private enum UTF16Unit {
  static let space = unit(" ")
  static let newline = unit("\n")
  static let backslash = unit("\\")
  static let backtick = unit("`")
  static let underscore = unit("_")
  static let dot = unit(".")
  static let zero = unit("0")
  static let nine = unit("9")
  static let lowercaseA = unit("a")
  static let lowercaseZ = unit("z")
  static let uppercaseA = unit("A")
  static let uppercaseZ = unit("Z")

  private static func unit(_ scalar: Unicode.Scalar) -> UInt16 {
    UInt16(UInt8(ascii: scalar))
  }
}
