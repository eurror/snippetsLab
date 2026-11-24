import Foundation

enum LibrarySection: Hashable, Sendable {
    case all
    case pinned
    case uncategorized
    case trash
    case folder(UUID)
    case tag(UUID)

    func contains(_ snippet: Snippet) -> Bool {
        if case .trash = self {
            return snippet.isInTrash
        }
        guard !snippet.isInTrash else { return false }
        switch self {
        case .all, .trash:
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
