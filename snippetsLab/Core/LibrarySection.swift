import Foundation

enum LibrarySection: Hashable, Sendable {
  case all
  case pinned
  case uncategorized
  case trash
  case folder(UUID)
  case tag(UUID)

  var fetchPredicate: Predicate<Snippet> {
    switch self {
    case .trash:
      return #Predicate<Snippet> { $0.deletedAt != nil }
    case .pinned:
      return #Predicate<Snippet> { $0.deletedAt == nil && $0.isPinned }
    case .uncategorized:
      return #Predicate<Snippet> { $0.deletedAt == nil && $0.folder == nil }
    case .all, .folder, .tag:
      return #Predicate<Snippet> { $0.deletedAt == nil }
    }
  }

  func visibleSnippets(in snippets: [Snippet], matching query: String) -> [Snippet] {
    let search = SnippetSearch(query: query)
    var pinned: [Snippet] = []
    var regular: [Snippet] = []
    for snippet in snippets where contains(snippet) && search.matches(snippet) {
      if snippet.isPinned {
        pinned.append(snippet)
      } else {
        regular.append(snippet)
      }
    }
    guard !pinned.isEmpty else { return regular }
    guard !regular.isEmpty else { return pinned }
    pinned.append(contentsOf: regular)
    return pinned
  }

  func contains(_ snippet: Snippet) -> Bool {
    if snippet.isInTrash { return self == .trash }
    switch self {
    case .trash:
      return false
    case .all:
      return true
    case .pinned:
      return snippet.isPinned
    case .uncategorized:
      return snippet.folder == nil
    case .folder(let folderID):
      return Self.folder(snippet.folder, isOrDescendsFrom: folderID)
    case .tag(let tagID):
      return (snippet.tags ?? []).contains { $0.id == tagID }
    }
  }

  private static func folder(_ folder: Folder?, isOrDescendsFrom ancestorID: UUID) -> Bool {
    var current = folder
    while let candidate = current {
      if candidate.id == ancestorID {
        return true
      }
      current = candidate.parent
    }
    return false
  }
}

extension SnippetSearch {
  func matches(_ snippet: Snippet) -> Bool {
    guard !isEmpty else { return true }
    var terms = self
    if terms.consume(snippet.title) { return true }
    for tag in snippet.tags ?? [] {
      if terms.consume(tag.title) { return true }
    }
    if let folder = snippet.folder, terms.consume(folder.title) { return true }
    for fragment in snippet.fragments ?? [] {
      if terms.consume(fragment.title) || terms.consume(fragment.note)
        || terms.consume(fragment.content)
      {
        return true
      }
    }
    return false
  }
}
