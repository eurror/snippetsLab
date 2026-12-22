import SwiftData
import SwiftUI

struct SnippetListView: View {
  let section: LibrarySection
  @Binding var selection: Snippet?
  @State private var searchText = ""
  @State private var query = ""

  var body: some View {
    SnippetResults(section: section, selection: $selection, query: query)
      .disabled(query != searchText)
      .searchable(text: $searchText, prompt: "Search Snippets")
      .task(id: searchText) {
        if !searchText.isEmpty {
          try? await Task.sleep(for: .milliseconds(120))
        }
        guard !Task.isCancelled else { return }
        query = searchText
      }
  }
}

private struct SnippetResults: View {
  let section: LibrarySection
  @Binding var selection: Snippet?
  let query: String

  @Environment(\.modelContext) private var modelContext
  @Query private var snippets: [Snippet]
  @Query private var folders: [Folder]
  @Query private var tags: [SnippetTag]

  init(section: LibrarySection, selection: Binding<Snippet?>, query: String) {
    self.section = section
    self._selection = selection
    self.query = query
    _snippets = Query(filter: section.fetchPredicate, sort: \Snippet.modifiedAt, order: .reverse)
    if case .folder(let id) = section {
      _folders = Query(filter: #Predicate<Folder> { $0.id == id })
    } else {
      _folders = Query(filter: #Predicate<Folder> { _ in false })
    }
    if case .tag(let id) = section {
      _tags = Query(filter: #Predicate<SnippetTag> { $0.id == id })
    } else {
      _tags = Query(filter: #Predicate<SnippetTag> { _ in false })
    }
  }

  private var store: LibraryStore { LibraryStore(context: modelContext) }

  var body: some View {
    let visibleSnippets = section.visibleSnippets(in: snippets, matching: query)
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
        if query.isEmpty {
          ContentUnavailableView(emptyTitle, systemImage: "doc.text")
        } else {
          ContentUnavailableView.search(text: query)
        }
      }
    }
    .navigationTitle(title)
    .toolbar {
      if section == .trash {
        ToolbarItem(placement: .primaryAction) {
          Button("Empty Trash", systemImage: "trash.slash", role: .destructive) {
            selection = nil
            store.deleteFromTrash(visibleSnippets)
          }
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
      SnippetQuickAction(snippet: snippet).tint(.blue)
    } else {
      Button("Trash", systemImage: "trash", role: .destructive) { moveToTrash(snippet) }
    }
  }

  @ViewBuilder
  private func leadingActions(for snippet: Snippet) -> some View {
    if !snippet.isInTrash {
      SnippetQuickAction(snippet: snippet).tint(.orange)
    }
  }

  private var title: String {
    switch section {
    case .all: "All Snippets"
    case .pinned: "Pinned"
    case .uncategorized: "Uncategorized"
    case .trash: "Trash"
    case .folder: folders.first?.title ?? "Folder"
    case .tag: tags.first?.title ?? "Tag"
    }
  }

  private var emptyTitle: String {
    section == .trash ? "Trash Is Empty" : "No Snippets"
  }

  private func createSnippet() {
    selection = store.createSnippet(in: section, folder: folders.first, tag: tags.first)
  }

  private func moveToTrash(_ snippet: Snippet) {
    if selection == snippet { selection = nil }
    snippet.deletedAt = .now
  }

  private func deletePermanently(_ snippet: Snippet) {
    if selection == snippet { selection = nil }
    store.deleteFromTrash([snippet])
  }
}

struct SnippetQuickAction: View {
  let snippet: Snippet

  var body: some View {
    if snippet.isInTrash {
      Button("Restore", systemImage: "arrow.uturn.backward") { snippet.deletedAt = nil }
    } else {
      Button(
        snippet.isPinned ? "Unpin" : "Pin", systemImage: snippet.isPinned ? "pin.slash" : "pin"
      ) {
        snippet.isPinned.toggle()
      }
    }
  }
}

private struct SnippetRow: View {
  let snippet: Snippet

  var body: some View {
    let fragments = snippet.orderedFragments
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 6) {
        if snippet.isPinned {
          Image(systemName: "pin.fill")
            .font(.caption)
            .foregroundStyle(.orange)
        }
        Text(snippet.title.isEmpty ? Snippet.defaultTitle : snippet.title)
          .font(.headline)
          .lineLimit(1)
      }
      if let preview = preview(of: fragments.first) {
        Text(preview)
          .font(.system(.caption, design: .monospaced))
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }
      HStack(spacing: 8) {
        Text(languageSummary(for: fragments))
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

  private func preview(of fragment: Fragment?) -> String? {
    guard let content = fragment?.content.drop(while: \.isWhitespace), !content.isEmpty else {
      return nil
    }
    let lines = content.prefix(512).split(
      maxSplits: 2, omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    return lines.prefix(2).joined(separator: "\n")
  }

  private func languageSummary(for fragments: [Fragment]) -> String {
    if fragments.count == 1 { return fragments[0].language.displayName }
    var seen = Set<String>()
    var names: [String] = []
    for fragment in fragments {
      let language = fragment.language
      if seen.insert(language.id).inserted { names.append(language.displayName) }
    }
    return names.joined(separator: ", ")
  }
}
