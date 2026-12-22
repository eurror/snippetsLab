import Foundation
import SwiftData

@Model
nonisolated final class Snippet {
  var id: UUID = UUID()
  var title: String = ""
  var createdAt: Date = Date.now
  var modifiedAt: Date = Date.now
  var isPinned: Bool = false
  var deletedAt: Date?
  var folder: Folder?
  var tags: [SnippetTag]? = []
  @Relationship(deleteRule: .cascade, inverse: \Fragment.snippet)
  var fragments: [Fragment]? = []

  init(id: UUID = UUID(), title: String, createdAt: Date = .now, modifiedAt: Date = .now) {
    self.id = id
    self.title = title
    self.createdAt = createdAt
    self.modifiedAt = modifiedAt
  }

  var orderedFragments: [Fragment] {
    let items = fragments ?? []
    return items.count > 1 ? items.sorted { $0.position < $1.position } : items
  }

  var isInTrash: Bool { deletedAt != nil }

  var sortedTags: [SnippetTag] {
    let items = tags ?? []
    guard items.count > 1 else { return items }
    return items.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
  }

  static let defaultTitle = "Untitled Snippet"

  @discardableResult
  func appendFragment(
    title: String = "Fragment", languageID: String = CodeLanguage.plainText.id, content: String = ""
  ) -> Fragment {
    var current = fragments ?? []
    let fragment = Fragment(
      title: title, languageID: languageID, content: content, position: current.count)
    current.append(fragment)
    fragments = current
    touch()
    return fragment
  }

  @discardableResult
  func removeFragment(_ fragment: Fragment) -> Bool {
    var current = orderedFragments
    guard current.count > 1, let index = current.firstIndex(of: fragment) else { return false }
    current.remove(at: index)
    fragments = current
    for (position, remaining) in current.enumerated() where remaining.position != position {
      remaining.position = position
    }
    touch()
    return true
  }

  func setTag(_ tag: SnippetTag, selected: Bool) {
    var current = tags ?? []
    guard current.contains(tag) != selected else { return }
    if selected {
      current.append(tag)
    } else {
      current.removeAll { $0 == tag }
    }
    tags = current
    touch()
  }

  func touch(at date: Date = .now) {
    modifiedAt = date
  }
}

@Model
nonisolated final class Fragment {
  var id: UUID = UUID()
  var title: String = ""
  var languageID: String = CodeLanguage.plainText.id
  var content: String = ""
  var note: String = ""
  var position: Int = 0
  var createdAt: Date = Date.now
  var modifiedAt: Date = Date.now
  var snippet: Snippet?

  init(
    id: UUID = UUID(),
    title: String,
    languageID: String,
    content: String,
    note: String = "",
    position: Int,
    createdAt: Date = .now,
    modifiedAt: Date = .now
  ) {
    self.id = id
    self.title = title
    self.languageID = languageID
    self.content = content
    self.note = note
    self.position = position
    self.createdAt = createdAt
    self.modifiedAt = modifiedAt
  }

  var language: CodeLanguage { CodeLanguage.language(withID: languageID) }

  func touch(at date: Date = .now) {
    modifiedAt = date
    snippet?.touch(at: date)
  }
}

@Model
nonisolated final class Folder {
  var id: UUID = UUID()
  var title: String = ""
  var position: Int = 0
  var parent: Folder?
  @Relationship(deleteRule: .cascade, inverse: \Folder.parent)
  var children: [Folder]? = []
  @Relationship(deleteRule: .nullify, inverse: \Snippet.folder)
  var snippets: [Snippet]? = []

  init(id: UUID = UUID(), title: String, position: Int = 0, parent: Folder? = nil) {
    self.id = id
    self.title = title
    self.position = position
    self.parent = parent
  }

  var orderedChildren: [Folder] {
    let items = children ?? []
    return items.count > 1 ? items.sorted { $0.position < $1.position } : items
  }
}

@Model
nonisolated final class SnippetTag {
  var id: UUID = UUID()
  var title: String = ""
  @Relationship(deleteRule: .nullify, inverse: \Snippet.tags)
  var snippets: [Snippet]? = []

  init(id: UUID = UUID(), title: String) {
    self.id = id
    self.title = title
  }
}
