import Foundation
import SwiftData

enum LibraryStore {
    static let schema = Schema([Snippet.self, Fragment.self, Folder.self, SnippetTag.self])

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: inMemory ? .none : .automatic
        )
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
