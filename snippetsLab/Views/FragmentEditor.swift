import SwiftUI

struct FragmentEditor: View {
  let fragment: Fragment
  @Binding var showsMarkdownPreview: Bool
  let isEditable: Bool

  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    let language = fragment.language
    VStack(spacing: 0) {
      controls(for: language)
      Divider()
      if language.isMarkdown && showsMarkdownPreview {
        MarkdownPreview(markdown: fragment.content, prefersDarkAppearance: colorScheme == .dark)
      } else {
        CodeEditor(text: binding(for: \.content), language: language, isEditable: isEditable)
      }
      Divider()
      TextField("Note", text: binding(for: \.note), axis: .vertical)
        .font(.footnote)
        .lineLimit(1...4)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .disabled(!isEditable)
    }
  }

  private func controls(for language: CodeLanguage) -> some View {
    HStack(spacing: 12) {
      TextField("Fragment Title", text: binding(for: \.title))
        .font(.subheadline)
        .disabled(!isEditable)
      Menu {
        Picker("Language", selection: binding(for: \.languageID)) {
          ForEach(CodeLanguage.all) { language in
            Text(language.displayName).tag(language.id)
          }
        }
      } label: {
        Label(language.displayName, systemImage: "chevron.left.forwardslash.chevron.right")
          .font(.footnote)
      }
      .disabled(!isEditable)
      if language.isMarkdown {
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
  }

  private func binding(for field: ReferenceWritableKeyPath<Fragment, String>) -> Binding<String> {
    Binding {
      fragment[keyPath: field]
    } set: { value in
      guard isEditable, !fragment[keyPath: field].utf8.elementsEqual(value.utf8) else { return }
      fragment[keyPath: field] = value
      fragment.touch()
    }
  }
}
