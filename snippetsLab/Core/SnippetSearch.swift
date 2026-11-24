import Foundation

struct SnippetSearch {
    private let words: [String]

    init(query: String) {
        words = query
            .split(whereSeparator: \.isWhitespace)
            .map { SnippetSearch.normalized(String($0)) }
    }

    var isEmpty: Bool { words.isEmpty }

    func matches(_ snippet: Snippet) -> Bool {
        guard !words.isEmpty else { return true }
        let haystack = SnippetSearch.normalized(searchableText(of: snippet))
        return words.allSatisfy { haystack.contains($0) }
    }

    private func searchableText(of snippet: Snippet) -> String {
        var parts = [snippet.title]
        parts.append(contentsOf: (snippet.tags ?? []).map(\.title))
        if let folderTitle = snippet.folder?.title {
            parts.append(folderTitle)
        }
        for fragment in snippet.fragments ?? [] {
            parts.append(fragment.title)
            parts.append(fragment.content)
            parts.append(fragment.note)
        }
        return parts.joined(separator: "\n")
    }

    private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }
}
