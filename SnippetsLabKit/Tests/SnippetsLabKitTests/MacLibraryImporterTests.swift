import Foundation
import SwiftData
import Testing
@testable import SnippetsLabKit

@MainActor
struct MacLibraryImporterTests {
    private let container: ModelContainer
    private let context: ModelContext

    init() throws {
        container = try LibraryStore.makeContainer(inMemory: true)
        context = container.mainContext
    }

    private var sampleBackupURL: URL {
        Bundle.module.url(forResource: "Sample.snippetslab-backup", withExtension: nil, subdirectory: "Fixtures")!
    }

    private func snippet(titled title: String) throws -> Snippet {
        try #require(try context.fetch(FetchDescriptor<Snippet>()).first { $0.title == title })
    }

    @Test func importsBackupIntoLibrary() throws {
        let summary = try MacLibraryImporter(context: context).importLibrary(at: sampleBackupURL)

        #expect(summary == ImportSummary(importedSnippets: 3, skippedSnippets: 0, importedFolders: 3, importedTags: 1))

        let rebase = try snippet(titled: "Rebase onto main")
        #expect(rebase.id == UUID(uuidString: "AAAAAAAA-0000-0000-0000-000000000001"))
        #expect(rebase.isPinned)
        #expect(rebase.folder?.title == "Git")
        #expect(rebase.folder?.parent?.title == "Shell")
        #expect(rebase.tags?.map(\.title) == ["deploy"])
        #expect(rebase.createdAt == ISO8601DateFormatter().date(from: "2026-06-03T07:34:44Z"))

        let fragments = rebase.orderedFragments
        #expect(fragments.map(\.title) == ["Command", "Config"])
        #expect(fragments.map(\.languageID) == ["bash", "yaml"])
        #expect(fragments[0].content == "git fetch origin\ngit rebase origin/main")
        #expect(fragments[0].note == "Run from repository root")

        let uncategorized = try snippet(titled: "Uncategorized query")
        #expect(uncategorized.folder == nil)
        #expect(uncategorized.orderedFragments.first?.languageID == CodeLanguage.plainText.id)
    }

    @Test func reimportingSameBackupSkipsExistingItems() throws {
        let importer = MacLibraryImporter(context: context)
        _ = try importer.importLibrary(at: sampleBackupURL)

        let summary = try importer.importLibrary(at: sampleBackupURL)

        #expect(summary == ImportSummary(importedSnippets: 0, skippedSnippets: 3, importedFolders: 0, importedTags: 0))
        #expect(try context.fetchCount(FetchDescriptor<Snippet>()) == 3)
        #expect(try context.fetchCount(FetchDescriptor<Folder>()) == 3)
        #expect(try context.fetchCount(FetchDescriptor<SnippetTag>()) == 1)
    }

    @Test func rejectsFolderWithoutLibraryJSON() throws {
        let emptyDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: emptyDirectory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: emptyDirectory) }

        #expect(throws: MacLibraryImportError.libraryJSONMissing) {
            try MacLibraryImporter(context: context).importLibrary(at: emptyDirectory)
        }
    }
}
