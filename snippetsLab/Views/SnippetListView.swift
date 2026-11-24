import SwiftData
import SwiftUI

struct SnippetListView: View {
    let section: LibrarySection
    @Binding var selection: Snippet?

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Snippet.modifiedAt, order: .reverse) private var snippets: [Snippet]
    @Query private var folders: [Folder]
    @Query private var tags: [SnippetTag]
    @State private var searchText = ""

    private var visibleSnippets: [Snippet] {
        let search = SnippetSearch(query: searchText)
        let matching = snippets.filter { section.contains($0) && search.matches($0) }
        return matching.filter(\.isPinned) + matching.filter { !$0.isPinned }
    }

    var body: some View {
        List(selection: $selection) {
            ForEach(visibleSnippets) { snippet in
                SnippetRow(snippet: snippet)
                    .tag(snippet)
                    .swipeActions(edge: .trailing) { trailingActions(for: snippet) }
                    .swipeActions(edge: .leading) { leadingActions(for: snippet) }
            }
        }
        .overlay {
            if visibleSnippets.isEmpty {
                if searchText.isEmpty {
                    ContentUnavailableView(emptyTitle, systemImage: "doc.text")
                } else {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search Snippets")
        .navigationTitle(title)
        .toolbar {
            if section == .trash {
                ToolbarItem(placement: .primaryAction) {
                    Button("Empty Trash", systemImage: "trash.slash", role: .destructive, action: emptyTrash)
                        .disabled(visibleSnippets.isEmpty)
                }
            } else {
                ToolbarItem(placement: .primaryAction) {
                    Button("New Snippet", systemImage: "square.and.pencil", action: createSnippet)
                }
            }
        }
    }

    @ViewBuilder
    private func trailingActions(for snippet: Snippet) -> some View {
        if snippet.isInTrash {
            Button("Delete", systemImage: "trash", role: .destructive) { deletePermanently(snippet) }
            Button("Restore", systemImage: "arrow.uturn.backward") { snippet.deletedAt = nil }
                .tint(.blue)
        } else {
            Button("Trash", systemImage: "trash", role: .destructive) { moveToTrash(snippet) }
        }
    }

    @ViewBuilder
    private func leadingActions(for snippet: Snippet) -> some View {
        if !snippet.isInTrash {
            Button(snippet.isPinned ? "Unpin" : "Pin", systemImage: snippet.isPinned ? "pin.slash" : "pin") {
                snippet.isPinned.toggle()
            }
            .tint(.orange)
        }
    }

    private var title: String {
        switch section {
        case .all: "All Snippets"
        case .pinned: "Pinned"
        case .uncategorized: "Uncategorized"
        case .trash: "Trash"
        case .folder(let id): folders.first { $0.id == id }?.title ?? "Folder"
        case .tag(let id): tags.first { $0.id == id }?.title ?? "Tag"
        }
    }

    private var emptyTitle: String {
        section == .trash ? "Trash Is Empty" : "No Snippets"
    }

    private func createSnippet() {
        let snippet = Snippet(title: "Untitled Snippet")
        modelContext.insert(snippet)
        snippet.appendFragment()
        switch section {
        case .folder(let id):
            snippet.folder = folders.first { $0.id == id }
        case .tag(let id):
            snippet.tags = tags.filter { $0.id == id }
        case .pinned:
            snippet.isPinned = true
        case .all, .uncategorized, .trash:
            break
        }
        selection = snippet
    }

    private func moveToTrash(_ snippet: Snippet) {
        if selection == snippet { selection = nil }
        snippet.deletedAt = .now
    }

    private func deletePermanently(_ snippet: Snippet) {
        if selection == snippet { selection = nil }
        modelContext.delete(snippet)
    }

    private func emptyTrash() {
        selection = nil
        visibleSnippets.forEach(modelContext.delete)
    }
}

private struct SnippetRow: View {
    let snippet: Snippet

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if snippet.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                Text(snippet.title.isEmpty ? "Untitled Snippet" : snippet.title)
                    .font(.headline)
                    .lineLimit(1)
            }
            if let preview {
                Text(preview)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            HStack(spacing: 8) {
                Text(languageSummary)
                Text(snippet.modifiedAt, format: .dateTime.day().month().year())
                ForEach(snippet.sortedTags) { tag in
                    Text("#\(tag.title)")
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .padding(.vertical, 2)
    }

    private var preview: String? {
        let content = snippet.orderedFragments.first?.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return content.isEmpty ? nil : content
    }

    private var languageSummary: String {
        let names = snippet.orderedFragments.map(\.language.displayName)
        var unique: [String] = []
        for name in names where !unique.contains(name) {
            unique.append(name)
        }
        return unique.joined(separator: ", ")
    }
}
