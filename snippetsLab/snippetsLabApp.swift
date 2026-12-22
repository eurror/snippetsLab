//
//  snippetsLabApp.swift
//  snippetsLab
//
//  Created by Evr on 04.11.2026.
//

import SwiftData
import SwiftUI

@main
struct SnippetsLabApp: App {
  @State private var library = Result { try LibraryStore.makeContainer() }

  var body: some Scene {
    WindowGroup {
      switch library {
      case .success(let container):
        ContentView().modelContainer(container)
      case .failure(let error):
        ContentUnavailableView {
          Label("Unable to Open Library", systemImage: "exclamationmark.triangle")
        } description: {
          Text(error.localizedDescription)
        } actions: {
          Button("Retry") { library = Result { try LibraryStore.makeContainer() } }
        }
      }
    }
  }
}
