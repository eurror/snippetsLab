import Foundation
import SwiftData

nonisolated struct ImportSummary: Equatable, Sendable {
  var importedSnippets = 0
  var skippedSnippets = 0
  var importedFolders = 0
  var importedTags = 0
}

actor MacLibraryImporter {
  static let shared = MacLibraryImporter()

  private init() {}

  // No suspension between reading existing IDs and saving, even across multiple windows.
  func importLibrary(at url: URL, into container: ModelContainer) throws -> ImportSummary {
    try Task.checkCancellation()
    let contents = try MacLibraryExport.read(from: url)
    try Task.checkCancellation()
    let context = ModelContext(container)
    context.autosaveEnabled = false
    return try ImportSession(context: context).insert(contents)
  }
}

nonisolated private struct ImportSession {
  let context: ModelContext

  func insert(_ contents: MacLibraryExport.Contents) throws -> ImportSummary {
    var summary = ImportSummary()
    var snippetIDs = Set<UUID>()
    try fetch(ids: Set(contents.snippets.map(\.uuid))) { ids in
      #Predicate<Snippet> { ids.contains($0.id) }
    } visit: {
      snippetIDs.insert($0.id)
    }

    var foldersByID: [UUID: Folder] = [:]
    try fetch(ids: contents.folderIDs) { ids in
      #Predicate<Folder> { ids.contains($0.id) }
    } visit: {
      foldersByID[$0.id] = $0
    }

    var tagsByID: [UUID: SnippetTag] = [:]
    try fetch(ids: contents.tagIDs) { ids in
      #Predicate<SnippetTag> { ids.contains($0.id) }
    } visit: {
      tagsByID[$0.id] = $0
    }

    func insertFolders(_ exportedFolders: [MacLibraryExport.Folder], parent: Folder?) {
      for (position, exported) in exportedFolders.enumerated() {
        let folder: Folder
        if let existing = foldersByID[exported.uuid] {
          folder = existing
        } else {
          folder = Folder(
            id: exported.uuid, title: exported.title, position: position, parent: parent)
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
      try Task.checkCancellation()
      guard snippetIDs.insert(exported.uuid).inserted else {
        summary.skippedSnippets += 1
        continue
      }
      let snippet = Snippet(
        id: exported.uuid, title: exported.title, createdAt: exported.dateCreated,
        modifiedAt: exported.dateModified)
      context.insert(snippet)
      snippet.isPinned = exported.pinned ?? false
      snippet.deletedAt = exported.dateDeleted
      snippet.folder = exported.folder.flatMap { foldersByID[$0] }
      snippet.tags = (exported.tags ?? []).compactMap { tagsByID[$0] }
      snippet.fragments = exported.fragments.enumerated().map { position, fragment in
        Fragment(fragment, position: position)
      }
      summary.importedSnippets += 1
    }

    try Task.checkCancellation()
    if context.hasChanges { try context.save() }
    return summary
  }

  private func fetch<Model: PersistentModel>(
    ids: Set<UUID>, predicate: ([UUID]) -> Predicate<Model>, visit: (Model) -> Void
  ) throws {
    // Bound both the SQL parameter count and the number of materialized models.
    let ids = Array(ids)
    let batchSize = 500
    for start in stride(from: 0, to: ids.count, by: batchSize) {
      try Task.checkCancellation()
      let batch = Array(ids[start...].prefix(batchSize))
      let descriptor = FetchDescriptor(predicate: predicate(batch))
      try context.fetch(descriptor).forEach(visit)
    }
  }
}

nonisolated extension Fragment {
  fileprivate convenience init(_ exported: MacLibraryExport.Fragment, position: Int) {
    self.init(
      id: exported.uuid, title: exported.title,
      languageID: CodeLanguage.language(forPygmentsLexer: exported.language).id,
      content: exported.content, note: exported.note ?? "", position: position,
      createdAt: exported.dateCreated,
      modifiedAt: exported.dateModified)
  }
}
