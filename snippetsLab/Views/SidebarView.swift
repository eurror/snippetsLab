import SwiftData
import SwiftUI

struct SidebarView: View {
    @Binding var selection: LibrarySection?

    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Folder> { $0.parent == nil }, sort: \Folder.position) private var rootFolders: [Folder]
    @Query(sort: \SnippetTag.title) private var tags: [SnippetTag]

    @State private var nameRequest: NameRequest?
    @State private var isImporting = false

    var body: some View {
        List(selection: $selection) {
            Section {
                Label("All Snippets", systemImage: "tray.full").tag(LibrarySection.all)
                Label("Pinned", systemImage: "pin").tag(LibrarySection.pinned)
                Label("Uncategorized", systemImage: "tray").tag(LibrarySection.uncategorized)
                Label("Trash", systemImage: "trash").tag(LibrarySection.trash)
            }

            Section("Folders") {
                ForEach(rootFolders) { folder in
                    FolderRow(folder: folder, nameRequest: $nameRequest, onDelete: delete)
                }
            }

            Section("Tags") {
                ForEach(tags) { tag in
                    Label(tag.title, systemImage: "tag")
                        .tag(LibrarySection.tag(tag.id))
                        .contextMenu {
                            Button("Rename", systemImage: "pencil") {
                                nameRequest = .renameTag(tag)
                            }
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                delete(tag)
                            }
                        }
                }
            }
        }
        .navigationTitle("SnippetsLab")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Add", systemImage: "plus") {
                    Button("New Folder", systemImage: "folder.badge.plus") { nameRequest = .newFolder(parent: nil) }
                    Button("New Tag", systemImage: "tag") { nameRequest = .newTag }
                    Divider()
                    Button("Import from SnippetsLab for Mac…", systemImage: "square.and.arrow.down") { isImporting = true }
                }
            }
        }
        .sheet(item: $nameRequest) { request in
            NameEntrySheet(request: request, onSave: save)
        }
        .libraryImporter(isPresented: $isImporting)
    }

    private func save(_ name: String, for request: NameRequest) {
        switch request {
        case .newFolder(let parent):
            let siblingCount = parent?.children?.count ?? rootFolders.count
            let folder = Folder(title: name, position: siblingCount, parent: parent)
            modelContext.insert(folder)
            selection = .folder(folder.id)
        case .renameFolder(let folder):
            folder.title = name
        case .newTag:
            let tag = SnippetTag(title: name)
            modelContext.insert(tag)
            selection = .tag(tag.id)
        case .renameTag(let tag):
            tag.title = name
        }
    }

    private func delete(_ folder: Folder) {
        if case .folder = selection { selection = .all }
        modelContext.delete(folder)
    }

    private func delete(_ tag: SnippetTag) {
        if selection == .tag(tag.id) { selection = .all }
        modelContext.delete(tag)
    }
}

private struct FolderRow: View {
    let folder: Folder
    @Binding var nameRequest: NameRequest?
    let onDelete: (Folder) -> Void

    var body: some View {
        if folder.orderedChildren.isEmpty {
            label
        } else {
            DisclosureGroup {
                ForEach(folder.orderedChildren) { child in
                    FolderRow(folder: child, nameRequest: $nameRequest, onDelete: onDelete)
                }
            } label: {
                label
            }
        }
    }

    private var label: some View {
        Label(folder.title, systemImage: "folder")
            .tag(LibrarySection.folder(folder.id))
            .contextMenu {
                Button("New Subfolder", systemImage: "folder.badge.plus") { nameRequest = .newFolder(parent: folder) }
                Button("Rename", systemImage: "pencil") { nameRequest = .renameFolder(folder) }
                Button("Delete", systemImage: "trash", role: .destructive) { onDelete(folder) }
            }
    }
}

private enum NameRequest: Identifiable {
    case newFolder(parent: Folder?)
    case renameFolder(Folder)
    case newTag
    case renameTag(SnippetTag)

    var id: String {
        switch self {
        case .newFolder(let parent): "new-folder-\(parent?.id.uuidString ?? "root")"
        case .renameFolder(let folder): "rename-folder-\(folder.id)"
        case .newTag: "new-tag"
        case .renameTag(let tag): "rename-tag-\(tag.id)"
        }
    }

    var title: String {
        switch self {
        case .newFolder: "New Folder"
        case .renameFolder: "Rename Folder"
        case .newTag: "New Tag"
        case .renameTag: "Rename Tag"
        }
    }

    var initialName: String {
        switch self {
        case .renameFolder(let folder): folder.title
        case .renameTag(let tag): tag.title
        case .newFolder, .newTag: ""
        }
    }
}

private struct NameEntrySheet: View {
    let request: NameRequest
    let onSave: (String, NameRequest) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                    .submitLabel(.done)
                    .onSubmit(save)
            }
            .navigationTitle(request.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
        }
        .presentationDetents([.height(200)])
        .onAppear { name = request.initialName }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        onSave(trimmedName, request)
        dismiss()
    }
}
