import Foundation

nonisolated struct CodeLanguage: Identifiable, Hashable, Sendable {
  let id: String
  let displayName: String
  let fileExtensions: [String]
  let pygmentsLexers: [String]

  var isMarkdown: Bool { id == Self.markdown.id }

  static let plainText = CodeLanguage(
    id: "text", displayName: "Plain Text", fileExtensions: ["txt"], pygmentsLexers: ["TextLexer"])
  static let markdown = CodeLanguage(
    id: "markdown", displayName: "Markdown", fileExtensions: ["md", "markdown"],
    pygmentsLexers: ["MarkdownLexer"])

  static let all: [CodeLanguage] = [
    plainText,
    markdown,
    .init(
      id: "bash", displayName: "Bash", fileExtensions: ["sh", "bash", "zsh"],
      pygmentsLexers: ["BashLexer", "BashSessionLexer", "ShellSessionLexer"]),
    .init(id: "c", displayName: "C", fileExtensions: ["c", "h"], pygmentsLexers: ["CLexer"]),
    .init(
      id: "cpp", displayName: "C++", fileExtensions: ["cpp", "cc", "hpp", "cxx"],
      pygmentsLexers: ["CppLexer"]),
    .init(
      id: "csharp", displayName: "C#", fileExtensions: ["cs"], pygmentsLexers: ["CSharpLexer"]),
    .init(id: "css", displayName: "CSS", fileExtensions: ["css"], pygmentsLexers: ["CssLexer"]),
    .init(id: "dart", displayName: "Dart", fileExtensions: ["dart"], pygmentsLexers: ["DartLexer"]),
    .init(
      id: "dockerfile", displayName: "Dockerfile", fileExtensions: ["dockerfile"],
      pygmentsLexers: ["DockerLexer"]),
    .init(id: "go", displayName: "Go", fileExtensions: ["go"], pygmentsLexers: ["GoLexer"]),
    .init(
      id: "graphql", displayName: "GraphQL", fileExtensions: ["graphql", "gql"],
      pygmentsLexers: ["GraphQLLexer"]),
    .init(
      id: "groovy", displayName: "Groovy", fileExtensions: ["groovy", "gradle"],
      pygmentsLexers: ["GroovyLexer"]),
    .init(
      id: "html", displayName: "HTML", fileExtensions: ["html", "htm"],
      pygmentsLexers: ["HtmlLexer"]),
    .init(
      id: "ini", displayName: "INI", fileExtensions: ["ini", "cfg", "conf", "properties"],
      pygmentsLexers: ["IniLexer", "PropertiesLexer"]),
    .init(id: "java", displayName: "Java", fileExtensions: ["java"], pygmentsLexers: ["JavaLexer"]),
    .init(
      id: "javascript", displayName: "JavaScript", fileExtensions: ["js", "mjs", "cjs", "jsx"],
      pygmentsLexers: ["JavascriptLexer"]),
    .init(id: "json", displayName: "JSON", fileExtensions: ["json"], pygmentsLexers: ["JsonLexer"]),
    .init(
      id: "kotlin", displayName: "Kotlin", fileExtensions: ["kt", "kts"],
      pygmentsLexers: ["KotlinLexer"]),
    .init(id: "lua", displayName: "Lua", fileExtensions: ["lua"], pygmentsLexers: ["LuaLexer"]),
    .init(
      id: "makefile", displayName: "Makefile", fileExtensions: ["mk"],
      pygmentsLexers: ["MakefileLexer"]),
    .init(
      id: "objectivec", displayName: "Objective-C", fileExtensions: ["m", "mm"],
      pygmentsLexers: ["ObjectiveCLexer"]),
    .init(
      id: "perl", displayName: "Perl", fileExtensions: ["pl", "pm"], pygmentsLexers: ["PerlLexer"]),
    .init(id: "php", displayName: "PHP", fileExtensions: ["php"], pygmentsLexers: ["PhpLexer"]),
    .init(
      id: "powershell", displayName: "PowerShell", fileExtensions: ["ps1", "psm1"],
      pygmentsLexers: ["PowerShellLexer"]),
    .init(
      id: "python", displayName: "Python", fileExtensions: ["py"],
      pygmentsLexers: ["PythonLexer", "Python2Lexer"]),
    .init(id: "ruby", displayName: "Ruby", fileExtensions: ["rb"], pygmentsLexers: ["RubyLexer"]),
    .init(id: "rust", displayName: "Rust", fileExtensions: ["rs"], pygmentsLexers: ["RustLexer"]),
    .init(
      id: "scala", displayName: "Scala", fileExtensions: ["scala"], pygmentsLexers: ["ScalaLexer"]),
    .init(id: "scss", displayName: "SCSS", fileExtensions: ["scss"], pygmentsLexers: ["ScssLexer"]),
    .init(
      id: "sql", displayName: "SQL", fileExtensions: ["sql"],
      pygmentsLexers: ["SqlLexer", "PostgresLexer", "MySqlLexer", "TransactSqlLexer"]),
    .init(
      id: "swift", displayName: "Swift", fileExtensions: ["swift"], pygmentsLexers: ["SwiftLexer"]),
    .init(
      id: "toml", displayName: "TOML", fileExtensions: ["toml"], pygmentsLexers: ["TOMLLexer"]),
    .init(
      id: "typescript", displayName: "TypeScript", fileExtensions: ["ts", "tsx"],
      pygmentsLexers: ["TypeScriptLexer"]),
    .init(
      id: "xml", displayName: "XML", fileExtensions: ["xml", "plist", "svg"],
      pygmentsLexers: ["XmlLexer"]),
    .init(
      id: "yaml", displayName: "YAML", fileExtensions: ["yml", "yaml"],
      pygmentsLexers: ["YamlLexer"]),
  ]

  private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
  private static let byLexer = index(by: \.pygmentsLexers)
  private static let byExtension = index(by: \.fileExtensions)
  private static let fenceAliases = ["shell": "bash", "objc": "objectivec", "c++": "cpp"]

  private static func index(by keys: KeyPath<CodeLanguage, [String]>) -> [String: CodeLanguage] {
    all.reduce(into: [:]) { result, language in
      for key in language[keyPath: keys] { result[key] = language }
    }
  }

  static func language(withID id: String) -> CodeLanguage {
    byID[id] ?? plainText
  }

  static func language(forPygmentsLexer lexer: String) -> CodeLanguage {
    byLexer[lexer] ?? plainText
  }

  static func language(forFileExtension fileExtension: String) -> CodeLanguage? {
    byExtension[fileExtension.lowercased()]
  }

  static func language(forFence name: String) -> CodeLanguage {
    let key = name.lowercased()
    return byID[fenceAliases[key] ?? key] ?? byExtension[key] ?? plainText
  }
}
