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

    @Test func trashOverridesPinFolderAndTag() {
        trashed.isPinned = true
        trashed.tags = [tag]
        #expect(titles(in: .pinned) == ["Rebase"])
        #expect(titles(in: .folder(parentFolder.id)) == ["Rebase"])
        #expect(titles(in: .tag(tag.id)) == ["Rebase"])
        #expect(titles(in: .trash) == ["Old"])
    }

    @Test func databaseFilteringPreservesMembership() throws {
        let context = container.mainContext
        try context.save()
        let sections: [LibrarySection] = [
            .all, .pinned, .uncategorized, .trash, .folder(parentFolder.id), .tag(tag.id)
        ]
        for section in sections {
            let fetched = try context.fetch(FetchDescriptor<Snippet>(predicate: section.fetchPredicate))
            switch section {
            case .folder, .tag:
                #expect(Set(fetched.map(\.id)) == [pinnedInChild.id, uncategorized.id])
            default:
                #expect(Set(fetched.map(\.title)) == titles(in: section))
            }
            let results = section.visibleSnippets(in: fetched, matching: "")
            #expect(Set(results.map(\.title)) == titles(in: section))
        }
    }

    @Test func appendsAfterGapsInFolderPositions() {
        let store = LibraryStore(context: container.mainContext)
        parentFolder.position = 2
        let root = store.createFolder(named: "New", parent: nil, roots: [parentFolder])
        #expect(root.position == 3)
        childFolder.position = 4
        let child = store.createFolder(named: "Child", parent: parentFolder, roots: [parentFolder, root])
        #expect(child.position == 5)
    }

    @Test func createsInSelectedSectionAndOnlyPurgesTrashedItems() throws {
        let store = LibraryStore(context: container.mainContext)
        let tagged = store.createSnippet(in: .tag(tag.id), folder: nil, tag: tag)
        let pinned = store.createSnippet(in: .pinned, folder: nil, tag: nil)
        let filed = store.createSnippet(in: .folder(childFolder.id), folder: childFolder, tag: nil)
        #expect(tagged.tags == [tag])
        #expect(pinned.isPinned)
        #expect(filed.folder == childFolder)
        #expect(filed.fragments?.count == 1)
        store.deleteFromTrash([trashed, tagged, pinned, filed])
        try container.mainContext.save()
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Snippet>()) == 5)
    }

    @Test func fragmentsKeepOrderAndCascadeOnDeletion() throws {
        let context = container.mainContext
        pinnedInChild.appendFragment(title: "First")
        pinnedInChild.appendFragment(title: "Second")
        try context.save()
        let reader = ModelContext(container)
        let saved = try #require(try reader.fetch(FetchDescriptor<Snippet>()).first { $0.isPinned })
        #expect(saved.orderedFragments.map(\.title) == ["First", "Second"])
        #expect(saved.orderedFragments.allSatisfy { $0.snippet == saved })
        reader.delete(saved)
        try reader.save()
        #expect(try reader.fetchCount(FetchDescriptor<Fragment>()) == 0)
    }

    @Test func filtersBeforeStablePinnedOrdering() {
        let secondPin = Snippet(title: "Loose pin")
        container.mainContext.insert(secondPin)
        secondPin.isPinned = true
        let items = [uncategorized, secondPin, trashed, pinnedInChild]
        #expect(LibrarySection.all.visibleSnippets(in: items, matching: "").map(\.title) ==
            ["Loose pin", "Rebase", "Loose"])
        #expect(LibrarySection.all.visibleSnippets(in: items, matching: "loose").map(\.title) ==
            ["Loose pin", "Loose"])
        #expect(LibrarySection.trash.visibleSnippets(in: items, matching: "loose").isEmpty)
    }

    @Test func removingFragmentsReindexesAndKeepsTheLastOne() throws {
        let context = container.mainContext
        let first = pinnedInChild.appendFragment()
        let second = pinnedInChild.appendFragment()
        let third = pinnedInChild.appendFragment()
        try context.save()
        let store = LibraryStore(context: context)
        try #require(store.delete(second, from: pinnedInChild))
        #expect(pinnedInChild.orderedFragments == [first, third])
        #expect(third.position == 1)
        try #require(store.delete(first, from: pinnedInChild))
        #expect(!store.delete(third, from: pinnedInChild))
        try context.save()
        #expect(pinnedInChild.orderedFragments == [third])
        #expect(third.position == 0)
        #expect(try context.fetchCount(FetchDescriptor<Fragment>()) == 1)
    }

    @Test func tagMembershipIsIdempotentAndFragmentEditsTouchTheParent() {
        pinnedInChild.setTag(tag, selected: true)
        #expect(pinnedInChild.tags == [tag])
        pinnedInChild.setTag(tag, selected: false)
        #expect(pinnedInChild.tags?.isEmpty == true)
        let fragment = pinnedInChild.appendFragment()
        let date = Date(timeIntervalSince1970: 42)
        fragment.touch(at: date)
        #expect(fragment.modifiedAt == date)
        #expect(pinnedInChild.modifiedAt == date)
    }
}
