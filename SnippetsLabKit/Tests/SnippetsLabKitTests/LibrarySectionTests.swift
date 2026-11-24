import Foundation
import SwiftData
import Testing
@testable import SnippetsLabKit

@MainActor
struct LibrarySectionTests {
    private let container: ModelContainer
    private let parentFolder = Folder(title: "Shell")
    private let childFolder = Folder(title: "Git")
    private let tag = SnippetTag(title: "deploy")
    private let pinnedInChild: Snippet
    private let uncategorized: Snippet
    private let trashed: Snippet

    init() throws {
        container = try LibraryStore.makeContainer(inMemory: true)
        let context = container.mainContext
        context.insert(parentFolder)
        childFolder.parent = parentFolder
        pinnedInChild = Snippet(title: "Rebase")
        uncategorized = Snippet(title: "Loose")
        trashed = Snippet(title: "Old")
        for snippet in [pinnedInChild, uncategorized, trashed] {
            context.insert(snippet)
        }
        pinnedInChild.folder = childFolder
        pinnedInChild.isPinned = true
        pinnedInChild.tags = [tag]
        trashed.folder = parentFolder
        trashed.deletedAt = .now
    }

    private func titles(in section: LibrarySection) -> Set<String> {
        Set([pinnedInChild, uncategorized, trashed].filter { section.contains($0) }.map(\.title))
    }

    @Test func builtInSectionsSeparateTrashFromLiveSnippets() {
        #expect(titles(in: .all) == ["Rebase", "Loose"])
        #expect(titles(in: .pinned) == ["Rebase"])
        #expect(titles(in: .uncategorized) == ["Loose"])
        #expect(titles(in: .trash) == ["Old"])
    }

    @Test func folderSectionIncludesSubfoldersAndTagSectionMatchesTag() {
        #expect(titles(in: .folder(parentFolder.id)) == ["Rebase"])
        #expect(titles(in: .folder(childFolder.id)) == ["Rebase"])
        #expect(titles(in: .tag(tag.id)) == ["Rebase"])
    }
}
