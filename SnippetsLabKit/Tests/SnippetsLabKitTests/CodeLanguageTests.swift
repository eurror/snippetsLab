import Testing
@testable import SnippetsLabKit

struct CodeLanguageTests {
    @Test func resolvesEveryCatalogEntryWithoutAmbiguity() {
        for language in CodeLanguage.all {
            #expect(CodeLanguage.language(withID: language.id) == language)
            for lexer in language.pygmentsLexers {
                #expect(CodeLanguage.language(forPygmentsLexer: lexer) == language)
            }
            for ext in language.fileExtensions {
                #expect(CodeLanguage.language(forFileExtension: ext.uppercased()) == language)
            }
        }
    }

    @Test func resolvesFenceAliasesExtensionsAndFallbacks() {
        #expect(CodeLanguage.language(forFence: "SHELL").id == "bash")
        #expect(CodeLanguage.language(forFence: "objc").id == "objectivec")
        #expect(CodeLanguage.language(forFence: "c++").id == "cpp")
        #expect(CodeLanguage.language(forFence: "TsX").id == "typescript")
        #expect(CodeLanguage.language(forFence: "unknown") == .plainText)
        #expect(CodeLanguage.language(forFileExtension: "unknown") == nil)
        #expect(CodeLanguage.language(forPygmentsLexer: "unknown") == .plainText)
    }
}
