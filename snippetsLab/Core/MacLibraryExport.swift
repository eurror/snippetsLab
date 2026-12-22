import Foundation

nonisolated enum MacLibraryImportError: LocalizedError, Equatable {
  case libraryJSONMissing
  case unsupportedSchema(String)
  case duplicateFragmentID
  case unreadableLibrary(String)

  var errorDescription: String? {
    switch self {
    case .libraryJSONMissing:
      "The selected item contains no library.json. Choose a SnippetsLab backup or a JSON export."
    case .unsupportedSchema(let schema):
      "Library schema \(schema) is not supported."
    case .duplicateFragmentID:
      "A snippet contains multiple fragments with the same identifier."
    case .unreadableLibrary(let reason):
      "The library could not be read: \(reason)"
    }
  }
}

nonisolated struct MacLibraryExport: Decodable, Sendable {
  let schema: String
  let contents: Contents

  static func read(from url: URL) throws -> Contents {
    let file = url.pathExtension.lowercased() == "json" ? url : url.appending(path: "library.json")
    guard file == url || FileManager.default.fileExists(atPath: file.path(percentEncoded: false))
    else {
      throw MacLibraryImportError.libraryJSONMissing
    }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let export: Self
    do {
      let data = try Data(contentsOf: file, options: .mappedIfSafe)
      export = try decoder.decode(Self.self, from: data)
    } catch {
      throw MacLibraryImportError.unreadableLibrary(error.localizedDescription)
    }
    guard export.schema.split(separator: ".").first == "2" else {
      throw MacLibraryImportError.unsupportedSchema(export.schema)
    }
    for snippet in export.contents.snippets where snippet.fragments.count > 1 {
      var ids = Set<UUID>()
      guard snippet.fragments.allSatisfy({ ids.insert($0.uuid).inserted }) else {
        throw MacLibraryImportError.duplicateFragmentID
      }
    }
    return export.contents
  }

  struct Contents: Decodable, Sendable {
    let folders: [Folder]
    let tags: [Tag]
    let snippets: [Snippet]

    var folderIDs: Set<UUID> {
      var ids = Set(snippets.compactMap(\.folder))
      func collect(_ folders: [Folder]) {
        for folder in folders {
          ids.insert(folder.uuid)
          if let children = folder.children { collect(children) }
        }
      }
      collect(folders)
      return ids
    }

    var tagIDs: Set<UUID> {
      var ids = Set(tags.map(\.uuid))
      for snippet in snippets { ids.formUnion(snippet.tags ?? []) }
      return ids
    }
  }

  struct Folder: Decodable, Sendable {
    let uuid: UUID
    let title: String
    let children: [Folder]?
  }

  struct Tag: Decodable, Sendable {
    let uuid: UUID
    let title: String
  }

  struct Snippet: Decodable, Sendable {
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

  struct Fragment: Decodable, Sendable {
    let uuid: UUID
    let title: String
    let language: String
    let content: String
    let note: String?
    let dateCreated: Date
    let dateModified: Date
  }
}
