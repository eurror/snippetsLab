import Foundation
import SwiftData

struct ImportSummary: Equatable, Sendable {
    var importedSnippets = 0
    var skippedSnippets = 0
    var importedFolders = 0
    var importedTags = 0
}

enum MacLibraryImportError: LocalizedError, Equatable {
    case libraryJSONMissing
    case unsupportedSchema(String)
    case unreadableLibrary(String)

    var errorDescription: String? {
        switch self {
        case .libraryJSONMissing:
            "The selected item contains no library.json. Choose a SnippetsLab backup or a JSON export."
        case .unsupportedSchema(let schema):
            "Library schema \(schema) is not supported."
        case .unreadableLibrary(let reason):
            "The library could not be read: \(reason)"
        }
    }
}

struct MacLibraryImporter {
    static let supportedSchemaMajorVersion = "2"

    let context: ModelContext

    func importLibrary(at url: URL) throws -> ImportSummary {
        let export = try decodeExport(at: try libraryJSONURL(for: url))
        guard export.schema.split(separator: ".").first.map(String.init) == Self.supportedSchemaMajorVersion else {
            throw MacLibraryImportError.unsupportedSchema(export.schema)
        }
        return try insert(export.contents)
    }

    private func libraryJSONURL(for url: URL) throws -> URL {
        if url.pathExtension.lowercased() == "json" {
            return url
        }
        let candidate = url.appendingPathComponent("library.json")
        guard FileManager.default.fileExists(atPath: candidate.path) else {
            throw MacLibraryImportError.libraryJSONMissing
        }
        return candidate
    }

    private func decodeExport(at url: URL) throws -> MacLibraryExport {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode(MacLibraryExport.self, from: Data(contentsOf: url))
        } catch {
            throw MacLibraryImportError.unreadableLibrary(error.localizedDescription)
        }
    }

    private func insert(_ contents: MacLibraryExport.Contents) throws -> ImportSummary {
        var summary = ImportSummary()
        let existingSnippetIDs = Set(try context.fetch(FetchDescriptor<Snippet>()).map(\.id))
        var foldersByID = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<Folder>()).map { ($0.id, $0) })
        var tagsByID = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<SnippetTag>()).map { ($0.id, $0) })

        func insertFolders(_ exportedFolders: [MacLibraryExport.Folder], parent: Folder?) {
            for (position, exported) in exportedFolders.enumerated() {
                let folder: Folder
                if let existing = foldersByID[exported.uuid] {
                    folder = existing
                } else {
                    folder = Folder(id: exported.uuid, title: exported.title, position: position, parent: parent)
                    context.insert(folder)
                    foldersByID[exported.uuid] = folder
                    summary.importedFolders += 1
                }
                insertFolders(exported.children ?? [], parent: folder)
            }
        }
        insertFolders(contents.folders, parent: nil)

        for exported in contents.tags where tagsByID[exported.uuid] == nil {
            let tag = SnippetTag(id: exported.uuid, title: exported.title)
            context.insert(tag)
            tagsByID[exported.uuid] = tag
            summary.importedTags += 1
        }

        for exported in contents.snippets {
            guard !existingSnippetIDs.contains(exported.uuid) else {
                summary.skippedSnippets += 1
                continue
            }
            let snippet = Snippet(id: exported.uuid, title: exported.title, createdAt: exported.dateCreated, modifiedAt: exported.dateModified)
            context.insert(snippet)
            snippet.isPinned = exported.pinned ?? false
            snippet.deletedAt = exported.dateDeleted
            snippet.folder = exported.folder.flatMap { foldersByID[$0] }
            snippet.tags = (exported.tags ?? []).compactMap { tagsByID[$0] }
            snippet.fragments = exported.fragments.enumerated().map { position, fragment in
                Fragment(
                    id: fragment.uuid,
                    title: fragment.title,
                    languageID: CodeLanguage.language(forPygmentsLexer: fragment.language).id,
                    content: fragment.content,
                    note: fragment.note ?? "",
                    position: position,
                    createdAt: fragment.dateCreated,
                    modifiedAt: fragment.dateModified
                )
            }
            summary.importedSnippets += 1
        }

        try context.save()
        return summary
    }
}

private struct MacLibraryExport: Decodable {
    let schema: String
    let contents: Contents

    struct Contents: Decodable {
        let folders: [Folder]
        let tags: [Tag]
        let snippets: [Snippet]
    }

    struct Folder: Decodable {
        let uuid: UUID
        let title: String
        let children: [Folder]?
    }

    struct Tag: Decodable {
        let uuid: UUID
        let title: String
    }

    struct Snippet: Decodable {
        let uuid: UUID
        let title: String
        let folder: UUID?
        let tags: [UUID]?
        let pinned: Bool?
        let dateDeleted: Date?
        let dateCreated: Date
        let dateModified: Date
        let fragments: [Fragment]
    }

    struct Fragment: Decodable {
        let uuid: UUID
        let title: String
        let language: String
        let content: String
        let note: String?
        let dateCreated: Date
        let dateModified: Date
    }
}
