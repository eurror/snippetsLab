import Foundation
import SwiftData

struct LibraryStore {
  let context: ModelContext

  static let schema = Schema([Snippet.self, Fragment.self, Folder.self, SnippetTag.self])

  static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
    let configuration = ModelConfiguration(
      schema: schema,
      isStoredInMemoryOnly: inMemory,
      cloudKitDatabase: inMemory ? .none : .automatic
    )
    return try ModelContainer(for: schema, configurations: configuration)
  }

  func createSnippet(in section: LibrarySection, folder: Folder?, tag: SnippetTag?) -> Snippet {
    let snippet = Snippet(title: Snippet.defaultTitle)
    context.insert(snippet)
    snippet.appendFragment()
    switch section {
    case .folder(let id) where folder?.id == id:
      snippet.folder = folder
    case .tag(let id):
      if let tag, tag.id == id { snippet.tags = [tag] }
    case .pinned:
      snippet.isPinned = true
    default:
      break
    }
    return snippet
  }

  func createFolder(named name: String, parent: Folder?, roots: [Folder]) -> Folder {
    let siblings = parent.map { $0.children ?? [] } ?? roots
    let position = (siblings.lazy.map(\.position).max() ?? -1) + 1
    let folder = Folder(title: name, position: position, parent: parent)
    context.insert(folder)
    return folder
  }

  func createTag(named name: String) -> SnippetTag {
    let tag = SnippetTag(title: name)
    context.insert(tag)
    return tag
  }

  @discardableResult
  func delete(_ fragment: Fragment, from snippet: Snippet) -> Bool {
    guard snippet.removeFragment(fragment) else { return false }
    context.delete(fragment)
    return true
  }

  func deleteFromTrash(_ snippets: [Snippet]) {
    for snippet in snippets where snippet.isInTrash { context.delete(snippet) }
  }
}
