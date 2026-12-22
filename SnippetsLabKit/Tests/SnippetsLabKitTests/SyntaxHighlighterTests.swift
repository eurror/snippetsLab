import Foundation
import Testing
@testable import SnippetsLabKit

struct SyntaxHighlighterTests {
    private func tokens(_ text: String, _ languageID: String) -> [(SyntaxToken.Kind, String)] {
        let nsText = text as NSString
        return SyntaxHighlighter.tokens(in: text, language: CodeLanguage.language(withID: languageID))
            .map { ($0.kind, nsText.substring(with: $0.range)) }
    }

    @Test func classifiesKeywordsStringsNumbersAndComments() {
        let result = tokens("let greeting = \"hi \\\"you\\\"\" // say hi\nreturn 42", "swift")

        #expect(result.map(\.0) == [.keyword, .string, .comment, .keyword, .number])
        #expect(result.map(\.1) == ["let", "\"hi \\\"you\\\"\"", "// say hi", "return", "42"])
    }

    @Test func ignoresKeywordsInsideIdentifiersAndHandlesBlockComments() {
        let result = tokens("/* if */ letter_for = 1", "swift")

        #expect(result.map(\.0) == [.comment, .number])
    }

    @Test func usesLanguageSpecificCommentSyntax() {
        #expect(tokens("echo $HOME # home dir", "bash").map(\.1) == ["echo", "# home dir"])
        #expect(tokens("SELECT 1 -- one", "sql").map(\.0) == [.keyword, .number, .comment])
    }

    @Test func plainTextHasNoTokens() {
        #expect(tokens("if let x = 1 // c", "text").isEmpty)
    }

    @Test func toleratesUnterminatedStringsAndNonASCIIText() {
        let result = tokens("let 名前 = \"незакрыто", "swift")

        #expect(result.map(\.1) == ["let", "\"незакрыто"])
    }

    @Test func usesUTF16OffsetsAcrossMultilineTokens() {
        let result = tokens("😀 const name = `first\nsecond` /* open\nend", "javascript")
        #expect(result.map(\.1) == ["const", "`first\nsecond`", "/* open\nend"])
        #expect(result.map(\.0) == [.keyword, .string, .comment])
    }

    @Test func trailingEscapeDoesNotExtendRangePastEnd() {
        #expect(tokens("var x = \"abc\\", "swift").map(\.1) == ["var", "\"abc\\"])
    }

    @Test func recoversAtNewlinesAndRespectsLongDelimiters() {
        #expect(tokens("letπ π2 \"open\nreturn 0xFF", "swift").map(\.1) ==
            ["\"open", "return", "0xFF"])
        #expect(tokens("😀 <!-- \"x\" 7 -->42", "html").map(\.1) == ["<!-- \"x\" 7 -->", "42"])
    }

    @Test func indentationUsesTheCurrentLineAndValidatesUTF16Offsets() {
        let source = "😀\n\t  let x = 1" as NSString
        #expect(CodeIndentation.prefix(in: source, at: source.length) == "\t  ")
        #expect(CodeIndentation.prefix(in: source, at: 0) == "")
        #expect(CodeIndentation.prefix(in: source, at: NSNotFound) == "")
        #expect(CodeIndentation.prefix(in: "  first\n", at: 8) == "")
    }
}
