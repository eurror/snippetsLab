import Foundation

enum MarkdownRenderer {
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
        var parser = BlockParser(lines: markdown.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n"))
        return parser.renderBlocks().joined(separator: "\n")
    }

    static func escapeHTML(_ text: String) -> String {
        var escaped = ""
        escaped.reserveCapacity(text.count)
        for character in text {
            switch character {
            case "&": escaped += "&amp;"
            case "<": escaped += "&lt;"
            case ">": escaped += "&gt;"
            case "\"": escaped += "&quot;"
            default: escaped.append(character)
            }
        }
        return escaped
    }

    static func highlightedCodeHTML(_ code: String, language: CodeLanguage) -> String {
        let nsCode = code as NSString
        var html = ""
        var cursor = 0
        for token in SyntaxHighlighter.tokens(in: code, language: language) {
            html += escapeHTML(nsCode.substring(with: NSRange(location: cursor, length: token.range.location - cursor)))
            html += "<span class=\"tok-\(token.kind)\">\(escapeHTML(nsCode.substring(with: token.range)))</span>"
            cursor = NSMaxRange(token.range)
        }
        html += escapeHTML(nsCode.substring(from: cursor))
        return html
    }
}

private struct BlockParser {
    let lines: [String]
    var index = 0

    init(lines: [String]) {
        self.lines = lines
    }

    mutating func renderBlocks() -> [String] {
        var blocks: [String] = []
        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                index += 1
            } else if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                blocks.append(renderFencedCode(fence: String(trimmed.prefix(3)), info: String(trimmed.dropFirst(3))))
            } else if let heading = Self.heading(in: trimmed) {
                blocks.append("<h\(heading.level)>\(InlineRenderer.render(heading.text))</h\(heading.level)>")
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
                blocks.append(renderParagraph())
            }
        }
        return blocks
    }

    private mutating func renderFencedCode(fence: String, info: String) -> String {
        let languageName = info.trimmingCharacters(in: .whitespaces).split(separator: " ").first.map(String.init) ?? ""
        index += 1
        var codeLines: [String] = []
        while index < lines.count && !lines[index].trimmingCharacters(in: .whitespaces).hasPrefix(fence) {
            codeLines.append(lines[index])
            index += 1
        }
        index += 1
        let language = Self.codeLanguage(named: languageName)
        let classAttribute = languageName.isEmpty ? "" : " class=\"language-\(MarkdownRenderer.escapeHTML(languageName))\""
        let body = MarkdownRenderer.highlightedCodeHTML(codeLines.joined(separator: "\n"), language: language)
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
        while index < lines.count, lines[index].contains("|"), !lines[index].trimmingCharacters(in: .whitespaces).isEmpty {
            rows.append(Self.tableCells(in: lines[index]))
            index += 1
        }
        let header = headerCells.map { "<th>\(InlineRenderer.render($0))</th>" }.joined()
        let body = rows.map { row in
            "<tr>" + row.map { "<td>\(InlineRenderer.render($0))</td>" }.joined() + "</tr>"
        }
        return (["<table>", "<thead><tr>\(header)</tr></thead>", "<tbody>"] + body + ["</tbody>", "</table>"]).joined(separator: "\n")
    }

    private mutating func renderList() -> String {
        guard let first = Self.listItem(in: lines[index]) else { return "" }
        var items: [String] = []
        while index < lines.count, let item = Self.listItem(in: lines[index]), item.isOrdered == first.isOrdered {
            items.append(Self.renderListItem(item.text))
            index += 1
        }
        let tag = first.isOrdered ? "ol" : "ul"
        return (["<\(tag)>"] + items + ["</\(tag)>"]).joined(separator: "\n")
    }

    private static func renderListItem(_ text: String) -> String {
        for (marker, checked) in [("[ ] ", false), ("[x] ", true), ("[X] ", true)] where text.hasPrefix(marker) {
            let checkbox = checked ? "<input type=\"checkbox\" disabled checked>" : "<input type=\"checkbox\" disabled>"
            return "<li>\(checkbox) \(InlineRenderer.render(String(text.dropFirst(marker.count))))</li>"
        }
        return "<li>\(InlineRenderer.render(text))</li>"
    }

    private mutating func renderParagraph() -> String {
        var paragraphLines: [String] = []
        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let startsAnotherBlock = trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") || trimmed.hasPrefix(">")
                || Self.heading(in: trimmed) != nil || Self.listItem(in: line) != nil
            if trimmed.isEmpty || (!paragraphLines.isEmpty && startsAnotherBlock) {
                break
            }
            paragraphLines.append(trimmed)
            index += 1
        }
        return "<p>\(InlineRenderer.render(paragraphLines.joined(separator: "\n")))</p>"
    }

    private static func heading(in trimmed: String) -> (level: Int, text: String)? {
        let hashes = trimmed.prefix { $0 == "#" }.count
        guard (1...6).contains(hashes) else { return nil }
        let rest = trimmed.dropFirst(hashes)
        guard rest.isEmpty || rest.first == " " else { return nil }
        return (hashes, rest.trimmingCharacters(in: .whitespaces))
    }

    private static func isHorizontalRule(_ trimmed: String) -> Bool {
        let compact = trimmed.replacingOccurrences(of: " ", with: "")
        guard compact.count >= 3, let marker = compact.first, "-*_".contains(marker) else { return false }
        return compact.allSatisfy { $0 == marker }
    }

    private static func listItem(in line: String) -> (isOrdered: Bool, text: String)? {
        let trimmed = line.drop { $0 == " " }
        if let marker = trimmed.first, "-*+".contains(marker), trimmed.dropFirst().first == " " {
            return (false, String(trimmed.dropFirst(2)))
        }
        let digits = trimmed.prefix { $0.isASCII && $0.isNumber }
        guard !digits.isEmpty else { return nil }
        let afterDigits = trimmed.dropFirst(digits.count)
        guard let delimiter = afterDigits.first, ".)".contains(delimiter), afterDigits.dropFirst().first == " " else { return nil }
        return (true, String(afterDigits.dropFirst(2)))
    }

    private static func isTableSeparator(_ line: String) -> Bool {
        let cells = tableCells(in: line)
        return !cells.isEmpty && cells.allSatisfy { cell in
            let core = cell.trimmingCharacters(in: CharacterSet(charactersIn: ":"))
            return !core.isEmpty && core.allSatisfy { $0 == "-" }
        }
    }

    private static func tableCells(in line: String) -> [String] {
        var trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("|") { trimmed.removeFirst() }
        if trimmed.hasSuffix("|") { trimmed.removeLast() }
        return trimmed.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private static func codeLanguage(named name: String) -> CodeLanguage {
        let lowercased = name.lowercased()
        let aliases = ["sh": "bash", "shell": "bash", "zsh": "bash", "js": "javascript", "ts": "typescript", "py": "python", "yml": "yaml", "objc": "objectivec", "c++": "cpp"]
        let id = aliases[lowercased] ?? lowercased
        return CodeLanguage.all.first { $0.id == id } ?? CodeLanguage.language(forFileExtension: lowercased) ?? .plainText
    }
}

private enum InlineRenderer {
    static func render(_ text: String) -> String {
        let characters = Array(text)
        var html = ""
        var index = 0
        while index < characters.count {
            if characters[index] == "`", let close = firstIndex(of: ["`"], in: characters, after: index + 1) {
                html += "<code>\(MarkdownRenderer.escapeHTML(String(characters[(index + 1)..<close])))</code>"
                index = close + 1
            } else if let (tag, marker) = emphasis(at: index, in: characters),
                      let close = firstIndex(of: marker, in: characters, after: index + marker.count),
                      close > index + marker.count {
                html += "<\(tag)>\(render(String(characters[(index + marker.count)..<close])))</\(tag)>"
                index = close + marker.count
            } else if characters[index] == "[", let link = link(at: index, in: characters) {
                let label = render(link.label)
                html += isSafeDestination(link.destination)
                    ? "<a href=\"\(MarkdownRenderer.escapeHTML(link.destination))\">\(label)</a>"
                    : label
                index = link.endIndex
            } else {
                html += MarkdownRenderer.escapeHTML(String(characters[index]))
                index += 1
            }
        }
        return html
    }

    private static func emphasis(at index: Int, in characters: [Character]) -> (tag: String, marker: [Character])? {
        for (marker, tag) in [("**", "strong"), ("__", "strong"), ("~~", "del"), ("*", "em")] {
            let markerCharacters = Array(marker)
            if index + markerCharacters.count <= characters.count,
               Array(characters[index..<(index + markerCharacters.count)]) == markerCharacters {
                return (tag, markerCharacters)
            }
        }
        return nil
    }

    private static func firstIndex(of marker: [Character], in characters: [Character], after start: Int) -> Int? {
        var index = start
        while index + marker.count <= characters.count {
            if Array(characters[index..<(index + marker.count)]) == marker {
                return index
            }
            index += 1
        }
        return nil
    }

    private static func link(at start: Int, in characters: [Character]) -> (label: String, destination: String, endIndex: Int)? {
        guard let labelEnd = firstIndex(of: ["]", "("], in: characters, after: start + 1) else { return nil }
        var depth = 1
        var index = labelEnd + 2
        while index < characters.count {
            if characters[index] == "(" { depth += 1 }
            if characters[index] == ")" {
                depth -= 1
                if depth == 0 {
                    let label = String(characters[(start + 1)..<labelEnd])
                    let destination = String(characters[(labelEnd + 2)..<index]).trimmingCharacters(in: .whitespaces)
                    return (label, destination, index + 1)
                }
            }
            index += 1
        }
        return nil
    }

    private static func isSafeDestination(_ destination: String) -> Bool {
        guard let colon = destination.firstIndex(of: ":") else { return true }
        let scheme = destination[..<colon].lowercased()
        return ["http", "https", "mailto", "snippetslab"].contains(scheme)
    }
}

enum PreviewStylesheet {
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
