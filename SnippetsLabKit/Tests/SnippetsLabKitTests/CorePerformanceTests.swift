import Foundation
import Testing

@testable import SnippetsLabKit

@Suite(.enabled(if: ProcessInfo.processInfo.environment["BENCHMARK"] == "1"), .serialized)
struct CorePerformanceTests {
    private func measure(_ name: String, expected: Int, operation: () -> Int) throws {
        try #require(operation() == expected)
        var samples: [Duration] = []
        for _ in 0..<7 {
            var result = 0
            samples.append(ContinuousClock().measure { result = operation() })
            try #require(result == expected)
        }
        print("\(name) median: \(samples.sorted()[samples.count / 2])")
    }

    @Test func highlighting() throws {
        let language = CodeLanguage.language(withID: "swift")
        let code = String(repeating: "let value = 42 // Example\nprint(\"Hello, world!\")\n", count: 10_000)
        try measure("Swift (10k blocks)", expected: 40_000) {
            SyntaxHighlighter.tokens(in: code, language: language).count
        }
    }

    @Test func markdown() throws {
        let text = String(repeating: "A **bold** word & `x`.\n\n", count: 3_000)
        let paragraph = "<p>A <strong>bold</strong> word &amp; <code>x</code>.</p>"
        try measure("Markdown (3k paragraphs)", expected: (paragraph.utf8.count + 1) * 3_000 - 1) {
            MarkdownRenderer.htmlBody(for: text).utf8.count
        }

        let code = String(repeating: "let x = 42\n", count: 5_000)
        let line = #"<span class="tok-keyword">let</span> x = <span class="tok-number">42</span>"#
        let language = CodeLanguage.language(withID: "swift")
        try measure("HTML (5k lines of Swift)", expected: (line.utf8.count + 1) * 5_000) {
            MarkdownRenderer.highlightedCodeHTML(code, language: language).utf8.count
        }
    }

    @Test func search() throws {
        let lines = String(repeating: "let value = performOperation()\n", count: 20)
        let fields = (0..<10_000).map { lines + ($0.isMultiple(of: 10) ? "return value" : "break") }
        let query = SnippetSearch(query: "VALUE return")
        try measure("Search (10k fields)", expected: 1_000) {
            fields.count { field in
                var terms = query
                return terms.consume(field)
            }
        }
    }
}
