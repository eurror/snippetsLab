import SwiftData
import SwiftUI

struct SnippetDetailView: View {
    @Bindable var snippet: Snippet

    @Query(sort: \Folder.title) private var folders: [Folder]
    @Query(sort: \SnippetTag.title) private var tags: [SnippetTag]
    @Environment(\.modelContext) private var modelContext
    @State private var selectedFragmentID: UUID?
    @State private var showsMarkdownPreview = false

    private var selectedFragment: Fragment? {
        snippet.orderedFragments.first { $0.id == selectedFragmentID } ?? snippet.orderedFragments.first
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if let fragment = selectedFragment {
                FragmentEditor(fragment: fragment, showsMarkdownPreview: $showsMarkdownPreview, isEditable: !snippet.isInTrash) {
                    snippet.touch()
                }
                .id(fragment.id)
            } else {
                ContentUnavailableView("No Fragments", systemImage: "doc.on.doc")
            }
        }
        .navigationTitle(snippet.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .onChange(of: snippet.title) { snippet.touch() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Title", text: $snippet.title)
                .font(.title3.weight(.semibold))
                .disabled(snippet.isInTrash)
            HStack(spacing: 8) {
                folderMenu
                tagsMenu
                Spacer()
            }
            .font(.footnote)
            fragmentTabs
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private var folderMenu: some View {
        Menu {
            Button("Uncategorized") { snippet.folder = nil }
            ForEach(folders) { folder in
                Button(folder.title) { snippet.folder = folder }
            }
        } label: {
            Label(snippet.folder?.title ?? "Uncategorized", systemImage: "folder")
        }
        .disabled(snippet.isInTrash)
    }

    private var tagsMenu: some View {
        Menu {
            ForEach(tags) { tag in
                Toggle(tag.title, isOn: tagBinding(tag))
            }
        } label: {
            Label(snippet.sortedTags.isEmpty ? "No Tags" : snippet.sortedTags.map(\.title).joined(separator: ", "), systemImage: "tag")
                .lineLimit(1)
        }
        .disabled(snippet.isInTrash || tags.isEmpty)
    }

    private func tagBinding(_ tag: SnippetTag) -> Binding<Bool> {
        Binding {
            (snippet.tags ?? []).contains(tag)
        } set: { isOn in
            var current = snippet.tags ?? []
            if isOn {
                current.append(tag)
            } else {
                current.removeAll { $0 == tag }
            }
            snippet.tags = current
            snippet.touch()
        }
    }

    private var fragmentTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(snippet.orderedFragments) { fragment in
                    Button {
                        selectedFragmentID = fragment.id
                    } label: {
                        Text(fragment.title.isEmpty ? "Fragment" : fragment.title)
                            .font(.footnote.weight(fragment.id == selectedFragment?.id ? .semibold : .regular))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(fragment.id == selectedFragment?.id ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        if snippet.orderedFragments.count > 1 && !snippet.isInTrash {
                            Button("Delete Fragment", systemImage: "trash", role: .destructive) { delete(fragment) }
                        }
                    }
                }
                if !snippet.isInTrash {
                    Button("Add Fragment", systemImage: "plus") {
                        let fragment = snippet.appendFragment(languageID: selectedFragment?.languageID ?? CodeLanguage.plainText.id)
                        selectedFragmentID = fragment.id
                        snippet.touch()
                    }
                    .labelStyle(.iconOnly)
                    .font(.footnote)
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            if let fragment = selectedFragment {
                Button("Copy", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = fragment.content
                }
                ShareLink(item: fragment.content, subject: Text(snippet.title))
            }
            if snippet.isInTrash {
                Button("Restore", systemImage: "arrow.uturn.backward") { snippet.deletedAt = nil }
            } else {
                Button(snippet.isPinned ? "Unpin" : "Pin", systemImage: snippet.isPinned ? "pin.slash" : "pin") {
                    snippet.isPinned.toggle()
                }
            }
        }
    }

    private func delete(_ fragment: Fragment) {
        if selectedFragmentID == fragment.id { selectedFragmentID = nil }
        snippet.fragments = (snippet.fragments ?? []).filter { $0 != fragment }
        modelContext.delete(fragment)
        for (position, remaining) in snippet.orderedFragments.enumerated() {
            remaining.position = position
        }
        snippet.touch()
    }
}

private struct FragmentEditor: View {
    @Bindable var fragment: Fragment
    @Binding var showsMarkdownPreview: Bool
    let isEditable: Bool
    let onChange: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                TextField("Fragment Title", text: $fragment.title)
                    .font(.subheadline)
                    .disabled(!isEditable)
                Menu {
                    Picker("Language", selection: $fragment.languageID) {
                        ForEach(CodeLanguage.all) { language in
                            Text(language.displayName).tag(language.id)
                        }
                    }
                } label: {
                    Label(fragment.language.displayName, systemImage: "chevron.left.forwardslash.chevron.right")
                        .font(.footnote)
                }
                .disabled(!isEditable)
                if fragment.language.isMarkdown {
                    Picker("Mode", selection: $showsMarkdownPreview) {
                        Image(systemName: "pencil").tag(false)
                        Image(systemName: "eye").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 96)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 6)
            Divider()

            if fragment.language.isMarkdown && showsMarkdownPreview {
                MarkdownPreview(markdown: fragment.content, prefersDarkAppearance: colorScheme == .dark)
            } else {
                CodeEditor(text: $fragment.content, language: fragment.language, isEditable: isEditable)
            }

            Divider()
            TextField("Note", text: $fragment.note, axis: .vertical)
                .font(.footnote)
                .lineLimit(1...4)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .disabled(!isEditable)
        }
        .onChange(of: fragment.content) { markModified() }
        .onChange(of: fragment.title) { markModified() }
        .onChange(of: fragment.note) { markModified() }
        .onChange(of: fragment.languageID) { markModified() }
    }

    private func markModified() {
        fragment.modifiedAt = .now
        onChange()
    }
}
