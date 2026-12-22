import Testing
@testable import SnippetsLabKit

struct SearchTermsTests {
    @Test func matchesWordsInDifferentFieldsWithoutJoiningThem() {
        var terms = SnippetSearch(query: " résumé  ｔｏｏｌｓ\nrésumé ")
        let results = ["Tools", "Res", "ume", "My RESUME"].map { terms.consume($0) }
        #expect(results == [false, false, false, true])
    }

    @Test func whitespaceMatchesEvenAnEmptyField() {
        var terms = SnippetSearch(query: " \t\n")
        let matches = terms.consume("")
        #expect(matches)
    }

    @Test func matchesOverlappingTermsAndFoldedFields() {
        var terms = SnippetSearch(query: "cafe caf c++")
        let results = ["", "Ｃ＋＋", "Décaféiné", "unrelated"].map { terms.consume($0) }
        #expect(results == [false, false, true, true])
    }
}
