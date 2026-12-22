import SwiftData
import SwiftUI

struct SnippetDetailView: View {
  @Bindable var snippet: Snippet

  @Environment(\.modelContext) private var modelContext
  @State private var selectedFragmentID: UUID?
  @State private var showsMarkdownPreview = false

  var body: some View {
    let fragments = snippet.orderedFragments
    let selected = fragments.first { $0.id == selectedFragmentID } ?? fragments.first
    VStack(spacing: 0) {
      header(fragments: fragments, selected: selected)
      Divider()
      if let fragment = selected {
        FragmentEditor(
          fragment: fragment, showsMarkdownPreview: $showsMarkdownPreview,
          isEditable: !snippet.isInTrash
        )
        .id(fragment.id)
      } else {
        ContentUnavailableView("No Fragments", systemImage: "doc.on.doc")
      }
    }
    .navigationTitle(snippet.title)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar { toolbarContent(for: selected) }
    .onChange(of: snippet.title) { snippet.touch() }
  }

  private func header(fragments: [Fragment], selected: Fragment?) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      TextField("Title", text: $snippet.title)
        .font(.title3.weight(.semibold))
        .disabled(snippet.isInTrash)
      SnippetOrganization(snippet: snippet)
      fragmentTabs(fragments, selected: selected)
    }
    .padding(.horizontal)
    .padding(.top, 8)
    .padding(.bottom, 6)
  }

  private func fragmentTabs(_ fragments: [Fragment], selected: Fragment?) -> some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 6) {
        ForEach(fragments) { fragment in
          let isSelected = fragment.id == selected?.id
          Button {
            selectedFragmentID = fragment.id
          } label: {
            Text(fragment.title.isEmpty ? "Fragment" : fragment.title)
              .font(.footnote.weight(isSelected ? .semibold : .regular))
              .padding(.horizontal, 10)
              .padding(.vertical, 5)
              .background(
                isSelected
                  ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.1), in: Capsule())
          }
          .buttonStyle(.plain)
          .contextMenu {
            if fragments.count > 1 && !snippet.isInTrash {
              Button("Delete Fragment", systemImage: "trash", role: .destructive) {
                delete(fragment)
              }
            }
          }
        }
        if !snippet.isInTrash {
          Button("Add Fragment", systemImage: "plus") {
            let fragment = snippet.appendFragment(
              languageID: selected?.languageID ?? CodeLanguage.plainText.id)
            selectedFragmentID = fragment.id
          }
          .labelStyle(.iconOnly)
          .font(.footnote)
        }
      }
    }
  }

  private func delete(_ fragment: Fragment) {
    let wasSelected = selectedFragmentID == fragment.id
    let store = LibraryStore(context: modelContext)
    if store.delete(fragment, from: snippet), wasSelected { selectedFragmentID = nil }
  }

  @ToolbarContentBuilder
  private func toolbarContent(for selected: Fragment?) -> some ToolbarContent {
    ToolbarItemGroup(placement: .primaryAction) {
      if let fragment = selected {
        Button("Copy", systemImage: "doc.on.doc") {
          UIPasteboard.general.string = fragment.content
        }
        ShareLink(item: fragment.content, subject: Text(snippet.title))
      }
      SnippetQuickAction(snippet: snippet)
    }
  }
}

private struct SnippetOrganization: View {
  let snippet: Snippet
  @Query(sort: \Folder.title) private var folders: [Folder]
  @Query(sort: \SnippetTag.title) private var tags: [SnippetTag]

  var body: some View {
    HStack(spacing: 8) {
      Menu {
        Button("Uncategorized") { snippet.folder = nil }
        ForEach(folders) { folder in
          Button(folder.title) { snippet.folder = folder }
        }
      } label: {
        Label(snippet.folder?.title ?? "Uncategorized", systemImage: "folder")
      }
      Menu {
        ForEach(tags) { tag in
          Toggle(tag.title, isOn: tagBinding(tag))
        }
      } label: {
        let selected = snippet.sortedTags
        Label(
          selected.isEmpty ? "No Tags" : selected.map(\.title).joined(separator: ", "),
          systemImage: "tag"
        )
        .lineLimit(1)
      }
      .disabled(tags.isEmpty)
      Spacer()
    }
    .font(.footnote)
    .disabled(snippet.isInTrash)
  }

  private func tagBinding(_ tag: SnippetTag) -> Binding<Bool> {
    Binding {
      snippet.tags?.contains(tag) == true
    } set: { isOn in
      snippet.setTag(tag, selected: isOn)
    }
  }
}
