//
//  snippetsLabApp.swift
//  snippetsLab
//
//  Created by Evr on 04.11.2026.
//

import SwiftData
import SwiftUI

@main
struct snippetsLabApp: App {
    private let modelContainer = Self.makeModelContainer()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }

    private static func makeModelContainer() -> ModelContainer {
        do {
            return try LibraryStore.makeContainer()
        } catch {
            fatalError("Unable to open the snippet library: \(error)")
        }
    }
}
