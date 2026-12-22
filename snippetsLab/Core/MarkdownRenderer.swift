import Foundation

nonisolated enum MarkdownRenderer {
  @concurrent
  static func renderDocument(for markdown: String, prefersDarkAppearance: Bool) async -> String {
    htmlDocument(for: markdown, prefersDarkAppearance: prefersDarkAppearance)
  }

  static func htmlDocument(for markdown: String, prefersDarkAppearance: Bool) -> String {
    """
    <!DOCTYPE html>
    <html class="\(prefersDarkAppearance ? "dark" : "light")">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <style>\(PreviewStylesheet.css)</style>
    </head>
    <body>
    \(htmlBody(for: markdown))
    </body>
    </html>
    """
  }

  static func htmlBody(for markdown: String) -> String {
    let normalized =
      markdown.utf8.contains(0x0D)
      ? markdown.replacingOccurrences(of: "\r\n", with: "\n") : markdown
    var parser = BlockParser(lines: normalized.components(separatedBy: "\n"))
    return parser.renderBlocks().joined(separator: "\n")
  }

  static func escapeHTML(_ text: String) -> String {
    var escaped = ""
    escaped.reserveCapacity(text.utf8.count)
    for character in text {
      appendEscaped(character, to: &escaped)
    }
    return escaped
  }

  static func appendEscaped(_ character: Character, to html: inout String) {
    switch character {
    case "&": html += "&amp;"
    case "<": html += "&lt;"
    case ">": html += "&gt;"
    case "\"": html += "&quot;"
    default: html.append(character)
    }
  }

  static func highlightedCodeHTML(_ code: String, language: CodeLanguage) -> String {
    guard let highlighter = SyntaxHighlighter(language: language) else { return escapeHTML(code) }
    let units = Array(code.utf16)
    let tokens = highlighter.tokens(in: units)
    guard !Task.isCancelled else { return "" }
    guard !tokens.isEmpty else { return escapeHTML(code) }
    var html = ""
    html.reserveCapacity(code.utf8.count)
    var cursor = 0
    for token in tokens {
      guard !Task.isCancelled else { return "" }
      let start = token.range.location
      appendCode(units[cursor..<start], to: &html)
      html += "<span class=\"tok-\(token.kind.rawValue)\">"
      cursor = NSMaxRange(token.range)
      appendCode(units[start..<cursor], to: &html)
      html += "</span>"
    }
    appendCode(units[cursor...], to: &html)
    return html
  }

  private static func appendCode(_ units: ArraySlice<UInt16>, to html: inout String) {
    guard !units.isEmpty else { return }
    for character in String(decoding: units, as: UTF16.self) {
      appendEscaped(character, to: &html)
    }
  }
}

nonisolated private struct BlockParser {
  let lines: [String]
  var index = 0

  init(lines: [String]) {
    self.lines = lines
  }

  mutating func renderBlocks() -> [String] {
    var blocks: [String] = []
    while index < lines.count && !Task.isCancelled {
      let line = lines[index]
      let trimmed = Self.trimmed(line)
      if trimmed.isEmpty {
        index += 1
      } else if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
        blocks.append(
          renderFencedCode(fence: String(trimmed.prefix(3)), info: String(trimmed.dropFirst(3))))
      } else if let heading = Self.heading(in: trimmed) {
        blocks.append(
          "<h\(heading.level)>\(InlineRenderer.render(heading.text))</h\(heading.level)>")
        index += 1
      } else if Self.isHorizontalRule(trimmed) {
        blocks.append("<hr>")
        index += 1
      } else if trimmed.hasPrefix(">") {
        blocks.append(renderBlockquote())
      } else if isTableStart() {
        blocks.append(renderTable())
      } else if Self.listItem(in: line) != nil {
        blocks.append(renderList())
      } else {
        blocks.append(renderParagraph(startingWith: trimmed))
      }
    }
    return blocks
  }

  private mutating func renderFencedCode(fence: String, info: String) -> String {
    let languageName =
      info.trimmingCharacters(in: .whitespaces).split(separator: " ").first.map(String.init) ?? ""
    index += 1
    let start = index
    while index < lines.count && !lines[index].trimmingCharacters(in: .whitespaces).hasPrefix(fence)
    {
      index += 1
    }
    let code = lines[start..<index].joined(separator: "\n")
    if index < lines.count { index += 1 }
    let language = CodeLanguage.language(forFence: languageName)
    let classAttribute =
      languageName.isEmpty ? "" : " class=\"language-\(MarkdownRenderer.escapeHTML(languageName))\""
    let body = MarkdownRenderer.highlightedCodeHTML(code, language: language)
    return "<pre><code\(classAttribute)>\(body)</code></pre>"
  }

  private mutating func renderBlockquote() -> String {
    var quotedLines: [String] = []
    while index < lines.count {
      let trimmed = lines[index].trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix(">") else { break }
      var content = trimmed.dropFirst()
      if content.first == " " {
        content = content.dropFirst()
      }
      quotedLines.append(String(content))
      index += 1
    }
    var inner = BlockParser(lines: quotedLines)
    return "<blockquote>\(inner.renderBlocks().joined(separator: "\n"))</blockquote>"
  }

  private func isTableStart() -> Bool {
    guard index + 1 < lines.count, lines[index].contains("|") else { return false }
    return Self.isTableSeparator(lines[index + 1])
  }

  private mutating func renderTable() -> String {
    let headerCells = Self.tableCells(in: lines[index])
    index += 2
    var rows: [[String]] = []
    while index < lines.count, lines[index].contains("|"),
      !lines[index].trimmingCharacters(in: .whitespaces).isEmpty
    {
      rows.append(Self.tableCells(in: lines[index]))
      index += 1
    }
    let header = headerCells.map { "<th>\(InlineRenderer.render($0))</th>" }.joined()
    let body = rows.map { row in
      "<tr>" + row.map { "<td>\(InlineRenderer.render($0))</td>" }.joined() + "</tr>"
    }
    return
      (["<table>", "<thead><tr>\(header)</tr></thead>", "<tbody>"] + body + [
        "</tbody>", "</table>",
      ]).joined(separator: "\n")
  }

  private mutating func renderList() -> String {
    guard let first = Self.listItem(in: lines[index]) else { return "" }
    var items: [String] = []
    while index < lines.count, let item = Self.listItem(in: lines[index]),
      item.isOrdered == first.isOrdered
    {
      items.append(Self.renderListItem(item.text))
      index += 1
    }
    let tag = first.isOrdered ? "ol" : "ul"
    return (["<\(tag)>"] + items + ["</\(tag)>"]).joined(separator: "\n")
  }

  private static func renderListItem(_ text: String) -> String {
    for (marker, checked) in [("[ ] ", false), ("[x] ", true), ("[X] ", true)]
    where text.hasPrefix(marker) {
      let checkbox =
        checked
        ? "<input type=\"checkbox\" disabled checked>" : "<input type=\"checkbox\" disabled>"
      return "<li>\(checkbox) \(InlineRenderer.render(String(text.dropFirst(marker.count))))</li>"
    }
    return "<li>\(InlineRenderer.render(text))</li>"
  }

  private mutating func renderParagraph(startingWith first: String) -> String {
    var paragraphLines = [first]
    index += 1
    while index < lines.count {
      let line = lines[index]
      let trimmed = Self.trimmed(line)
      if trimmed.isEmpty { break }
      let startsAnotherBlock =
        trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") || trimmed.hasPrefix(">")
        || Self.heading(in: trimmed) != nil || Self.listItem(in: line) != nil
      if startsAnotherBlock { break }
      paragraphLines.append(trimmed)
      index += 1
    }

    return "<p>\(InlineRenderer.render(paragraphLines.joined(separator: "\n")))</p>"
  }

  private static func trimmed(_ line: String) -> String {
    guard line.first?.isWhitespace == true || line.last?.isWhitespace == true else { return line }
    return line.trimmingCharacters(in: .whitespaces)
  }

  private static func heading(in trimmed: String) -> (level: Int, text: String)? {
    let hashes = trimmed.prefix { $0 == "#" }.count
    guard (1...6).contains(hashes) else { return nil }
    let rest = trimmed.dropFirst(hashes)
    guard rest.isEmpty || rest.first == " " else { return nil }
    return (hashes, rest.trimmingCharacters(in: .whitespaces))
  }

  private static func isHorizontalRule(_ trimmed: String) -> Bool {
    guard let marker = trimmed.first, "-*_".contains(marker) else { return false }
    var count = 0
    for character in trimmed where character != " " {
      guard character == marker else { return false }
      count += 1
    }
    return count >= 3
  }

  private static func listItem(in line: String) -> (isOrdered: Bool, text: String)? {
    let trimmed = line.drop { $0 == " " }
    if let marker = trimmed.first, "-*+".contains(marker), trimmed.dropFirst().first == " " {
      return (false, String(trimmed.dropFirst(2)))
    }
    let digits = trimmed.prefix { $0.isASCII && $0.isNumber }
    guard !digits.isEmpty else { return nil }
    let afterDigits = trimmed.dropFirst(digits.count)
    guard let delimiter = afterDigits.first, ".)".contains(delimiter),
      afterDigits.dropFirst().first == " "
    else { return nil }
    return (true, String(afterDigits.dropFirst(2)))
  }

  private static func isTableSeparator(_ line: String) -> Bool {
    let cells = tableCells(in: line)
    return !cells.isEmpty
      && cells.allSatisfy { cell in
        let core = cell.trimmingCharacters(in: CharacterSet(charactersIn: ":"))
        return !core.isEmpty && core.allSatisfy { $0 == "-" }
      }
  }

  private static func tableCells(in line: String) -> [String] {
    var trimmed = line.trimmingCharacters(in: .whitespaces)
    if trimmed.hasPrefix("|") { trimmed.removeFirst() }
    if trimmed.hasSuffix("|") { trimmed.removeLast() }
    return trimmed.split(separator: "|", omittingEmptySubsequences: false).map {
      $0.trimmingCharacters(in: .whitespaces)
    }
  }

}

nonisolated private enum PreviewStylesheet {
  static let css = """
    :root { color-scheme: light dark; }
    html.light { --text: #1d1d1f; --muted: #6e6e73; --background: #ffffff; --code-background: #f2f2f7; --border: #d2d2d7; --link: #0066cc;
      --keyword: #ad3da4; --string: #c41a16; --comment: #707f8c; --number: #1c00cf; }
    html.dark { --text: #f5f5f7; --muted: #a1a1a6; --background: #1c1c1e; --code-background: #2c2c2e; --border: #3a3a3c; --link: #4da3ff;
      --keyword: #ff7ab2; --string: #ff8170; --comment: #7f8c98; --number: #d9c97c; }
    body { font: -apple-system-body; color: var(--text); background: var(--background); margin: 16px; line-height: 1.5; word-wrap: break-word; }
    h1, h2, h3, h4, h5, h6 { line-height: 1.25; margin: 1.2em 0 0.5em; }
    h1 { font-size: 1.8em; } h2 { font-size: 1.45em; } h3 { font-size: 1.2em; }
    a { color: var(--link); text-decoration: none; }
    code { font-family: ui-monospace, Menlo, monospace; font-size: 0.9em; background: var(--code-background); border-radius: 4px; padding: 0.1em 0.3em; }
    pre { background: var(--code-background); border-radius: 8px; padding: 12px; overflow-x: auto; }
    pre code { background: none; padding: 0; }
    blockquote { margin: 0; padding-left: 12px; border-left: 3px solid var(--border); color: var(--muted); }
    table { border-collapse: collapse; display: block; overflow-x: auto; }
    th, td { border: 1px solid var(--border); padding: 4px 10px; }
    hr { border: none; border-top: 1px solid var(--border); }
    li input[type=checkbox] { margin-right: 4px; }
    .tok-keyword { color: var(--keyword); font-weight: 600; }
    .tok-string { color: var(--string); }
    .tok-comment { color: var(--comment); font-style: italic; }
    .tok-number { color: var(--number); }
    """
}
