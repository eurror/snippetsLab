import Foundation
import SwiftData
import Testing
@testable import SnippetsLabKit

@MainActor
struct SnippetSearchTests {
    private let container: ModelContainer
    private let snippet: Snippet

    init() throws {
        container = try LibraryStore.makeContainer(inMemory: true)
        let folder = Folder(title: "Infrastructure")
        let tag = SnippetTag(title: "deploy")
        snippet = Snippet(title: "Renew certificates")
        container.mainContext.insert(snippet)
        snippet.folder = folder
        snippet.tags = [tag]
        let fragment = snippet.appendFragment(title: "Certbot", languageID: "bash", content: "sudo certbot renew --dry-run")
        fragment.note = "Runs on the gateway host"
    }

    @Test(arguments: [
        "", "renew", "CERTIFICATES", "certbot dry", "infrastructure", "deploy", "gateway", "réNew",
    ])
    func matchesWhenEveryWordIsFound(query: String) {
        #expect(SnippetSearch(query: query).matches(snippet))
    }

    @Test(arguments: ["kubernetes", "renew kubernetes"])
    func rejectsWhenAnyWordIsMissing(query: String) {
        #expect(!SnippetSearch(query: query).matches(snippet))
    }
}
