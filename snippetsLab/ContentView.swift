//
//  ContentView.swift
//  snippetsLab
//
//  Created by Evr on 04.11.2026.
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @State private var selectedSection: LibrarySection? = .all
    @State private var selectedSnippet: Snippet?

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selectedSection)
        } content: {
            SnippetListView(section: selectedSection ?? .all, selection: $selectedSnippet)
        } detail: {
            if let selectedSnippet {
                SnippetDetailView(snippet: selectedSnippet)
                    .id(selectedSnippet.id)
            } else {
                ContentUnavailableView("No Snippet Selected", systemImage: "curlybraces", description: Text("Choose a snippet or create a new one."))
            }
        }
        .onChange(of: selectedSection) {
            selectedSnippet = nil
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(try! LibraryStore.makeContainer(inMemory: true))
}
