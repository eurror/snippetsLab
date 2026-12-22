import SwiftData
import SwiftUI
import UniformTypeIdentifiers

extension View {
  func libraryImporter(isPresented: Binding<Bool>) -> some View {
    modifier(LibraryImporterModifier(isPresented: isPresented))
  }
}

private struct LibraryImporterModifier: ViewModifier {
  @Binding var isPresented: Bool

  @Environment(\.modelContext) private var modelContext
  @State private var outcome: ImportOutcome?
  @State private var isImporting = false

  private static let importableTypes: [UTType] = [
    UTType(filenameExtension: "snippetslab-backup", conformingTo: .package),
    .json,
    .folder,
  ].compactMap { $0 }

  func body(content: Content) -> some View {
    content
      .disabled(isImporting)
      .overlay {
        if isImporting { ProgressView("Importing Library…") }
      }
      .fileImporter(isPresented: $isPresented, allowedContentTypes: Self.importableTypes) {
        result in
        guard !isImporting else { return }
        isImporting = true
        Task {
          defer { isImporting = false }
          outcome = await importLibrary(from: result)
        }
      }
      .alert(item: $outcome) { outcome in
        Alert(title: Text(outcome.title), message: Text(outcome.message))
      }
  }

  private func importLibrary(from result: Result<URL, Error>) async -> ImportOutcome {
    do {
      let url = try result.get()
      if modelContext.hasChanges { try modelContext.save() }
      let isAccessing = url.startAccessingSecurityScopedResource()
      defer {
        if isAccessing { url.stopAccessingSecurityScopedResource() }
      }
      let summary = try await MacLibraryImporter.shared.importLibrary(
        at: url, into: modelContext.container)
      return .success(summary)
    } catch {
      return .failure(error.localizedDescription)
    }
  }
}

private enum ImportOutcome: Identifiable {
  case success(ImportSummary)
  case failure(String)

  var id: String { title + message }

  var title: String {
    switch self {
    case .success: "Import Complete"
    case .failure: "Import Failed"
    }
  }

  var message: String {
    switch self {
    case .success(let summary):
      var lines = [
        "Snippets imported: \(summary.importedSnippets)", "Folders: \(summary.importedFolders)",
        "Tags: \(summary.importedTags)",
      ]
      if summary.skippedSnippets > 0 {
        lines.append("Already in library: \(summary.skippedSnippets)")
      }
      return lines.joined(separator: "\n")
    case .failure(let reason):
      return reason
    }
  }
}
