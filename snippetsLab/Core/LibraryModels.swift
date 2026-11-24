import Foundation
import SwiftData

@Model
final class Snippet {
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
        (fragments ?? []).sorted { $0.position < $1.position }
    }

    var isInTrash: Bool { deletedAt != nil }

    var sortedTags: [SnippetTag] {
        (tags ?? []).sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    @discardableResult
    func appendFragment(title: String = "Fragment", languageID: String = CodeLanguage.plainText.id, content: String = "") -> Fragment {
        let fragment = Fragment(title: title, languageID: languageID, content: content, position: (fragments ?? []).count)
        fragments = (fragments ?? []) + [fragment]
        return fragment
    }

    func touch() {
        modifiedAt = .now
    }
}

@Model
final class Fragment {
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
}

@Model
final class Folder {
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
        (children ?? []).sorted { $0.position < $1.position }
    }
}

@Model
final class SnippetTag {
    var id: UUID = UUID()
    var title: String = ""
    @Relationship(deleteRule: .nullify, inverse: \Snippet.tags)
    var snippets: [Snippet]? = []

    init(id: UUID = UUID(), title: String) {
        self.id = id
        self.title = title
    }
}
