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
}
