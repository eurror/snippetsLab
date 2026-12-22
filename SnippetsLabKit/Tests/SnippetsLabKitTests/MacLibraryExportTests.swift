import Foundation
import Testing

@testable import SnippetsLabKit

struct MacLibraryExportTests {
    @Test func readsBackupAndStandaloneJSON() throws {
        let backup = try #require(
            Bundle.module.url(
                forResource: "Sample.snippetslab-backup", withExtension: nil, subdirectory: "Fixtures"))
        for url in [backup, backup.appending(path: "library.json")] {
            let contents = try MacLibraryExport.read(from: url)
            #expect(contents.folderIDs.count == 3)
            #expect(contents.tagIDs.count == 1)
            let git = try #require(contents.folders.first?.children?.first)
            #expect(contents.snippets.first?.folder == git.uuid)
            #expect(contents.snippets.first?.fragments.map(\.language) == ["BashLexer", "YamlLexer"])
        }
    }

    @Test func rejectsAmbiguousFragmentIdentifiersBeforeInsertion() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let fields = """
            "title":"A","dateCreated":"2026-01-01T00:00:00Z","dateModified":"2026-01-01T00:00:00Z"
            """
        let fragment = #"{"uuid":"\#(UUID())",\#(fields),"language":"SwiftLexer","content":""}"#
        let json = """
            {"schema":"2","contents":{"folders":[],"tags":[],"snippets":[
              {"uuid":"\(UUID())",\(fields),"fragments":[\(fragment),\(fragment)]}
            ]}}
            """
        try Data(json.utf8).write(to: file)
        #expect(throws: MacLibraryImportError.duplicateFragmentID) {
            try MacLibraryExport.read(from: file)
        }
    }

    @Test func distinguishesMissingInvalidAndIncompatibleFiles() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "Test Backup \(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(throws: MacLibraryImportError.libraryJSONMissing) {
            try MacLibraryExport.read(from: directory)
        }
        let file = directory.appending(path: "library.json")
        try Data("{".utf8).write(to: file)
        #expect {
            try MacLibraryExport.read(from: directory)
        } throws: { error in
            if case MacLibraryImportError.unreadableLibrary = error { return true }
            return false
        }
        let json = #"{"schema":"3.0","contents":{"folders":[],"tags":[],"snippets":[]}}"#
        try Data(json.utf8).write(to: file)
        #expect(throws: MacLibraryImportError.unsupportedSchema("3.0")) {
            try MacLibraryExport.read(from: directory)
        }
    }
}
