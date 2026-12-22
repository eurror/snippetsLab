import Foundation

struct CodeLanguage: Identifiable, Hashable, Sendable {
  let id: String
  let displayName: String
  let fileExtensions: [String]
  let pygmentsLexers: [String]
  let lineCommentPrefix: String?

  init(
    id: String,
    displayName: String,
    fileExtensions: [String] = [],
    pygmentsLexers: [String] = [],
    lineCommentPrefix: String? = nil
  ) {
    self.id = id
    self.displayName = displayName
    self.fileExtensions = fileExtensions
    self.pygmentsLexers = pygmentsLexers
    self.lineCommentPrefix = lineCommentPrefix
  }

  var isMarkdown: Bool { id == CodeLanguage.markdown.id }

  static let plainText = CodeLanguage(
    id: "text", displayName: "Plain Text", fileExtensions: ["txt"], pygmentsLexers: ["TextLexer"])
  static let markdown = CodeLanguage(
    id: "markdown", displayName: "Markdown", fileExtensions: ["md", "markdown"],
    pygmentsLexers: ["MarkdownLexer"])

  static let all: [CodeLanguage] = [
    plainText,
    markdown,
    CodeLanguage(
      id: "bash", displayName: "Bash", fileExtensions: ["sh", "bash", "zsh"],
      pygmentsLexers: ["BashLexer", "BashSessionLexer", "ShellSessionLexer"], lineCommentPrefix: "#"
    ),
    CodeLanguage(
      id: "c", displayName: "C", fileExtensions: ["c", "h"], pygmentsLexers: ["CLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "cpp", displayName: "C++", fileExtensions: ["cpp", "cc", "hpp", "cxx"],
      pygmentsLexers: ["CppLexer"], lineCommentPrefix: "//"),
    CodeLanguage(
      id: "csharp", displayName: "C#", fileExtensions: ["cs"], pygmentsLexers: ["CSharpLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "css", displayName: "CSS", fileExtensions: ["css"], pygmentsLexers: ["CssLexer"]),
    CodeLanguage(
      id: "dart", displayName: "Dart", fileExtensions: ["dart"], pygmentsLexers: ["DartLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "dockerfile", displayName: "Dockerfile", fileExtensions: ["dockerfile"],
      pygmentsLexers: ["DockerLexer"], lineCommentPrefix: "#"),
    CodeLanguage(
      id: "go", displayName: "Go", fileExtensions: ["go"], pygmentsLexers: ["GoLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "graphql", displayName: "GraphQL", fileExtensions: ["graphql", "gql"],
      pygmentsLexers: ["GraphQLLexer"], lineCommentPrefix: "#"),
    CodeLanguage(
      id: "groovy", displayName: "Groovy", fileExtensions: ["groovy", "gradle"],
      pygmentsLexers: ["GroovyLexer"], lineCommentPrefix: "//"),
    CodeLanguage(
      id: "html", displayName: "HTML", fileExtensions: ["html", "htm"],
      pygmentsLexers: ["HtmlLexer"]),
    CodeLanguage(
      id: "ini", displayName: "INI", fileExtensions: ["ini", "cfg", "conf", "properties"],
      pygmentsLexers: ["IniLexer", "PropertiesLexer"], lineCommentPrefix: ";"),
    CodeLanguage(
      id: "java", displayName: "Java", fileExtensions: ["java"], pygmentsLexers: ["JavaLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "javascript", displayName: "JavaScript", fileExtensions: ["js", "mjs", "cjs", "jsx"],
      pygmentsLexers: ["JavascriptLexer"], lineCommentPrefix: "//"),
    CodeLanguage(
      id: "json", displayName: "JSON", fileExtensions: ["json"], pygmentsLexers: ["JsonLexer"]),
    CodeLanguage(
      id: "kotlin", displayName: "Kotlin", fileExtensions: ["kt", "kts"],
      pygmentsLexers: ["KotlinLexer"], lineCommentPrefix: "//"),
    CodeLanguage(
      id: "lua", displayName: "Lua", fileExtensions: ["lua"], pygmentsLexers: ["LuaLexer"],
      lineCommentPrefix: "--"),
    CodeLanguage(
      id: "makefile", displayName: "Makefile", fileExtensions: ["mk"],
      pygmentsLexers: ["MakefileLexer"], lineCommentPrefix: "#"),
    CodeLanguage(
      id: "objectivec", displayName: "Objective-C", fileExtensions: ["m", "mm"],
      pygmentsLexers: ["ObjectiveCLexer"], lineCommentPrefix: "//"),
    CodeLanguage(
      id: "perl", displayName: "Perl", fileExtensions: ["pl", "pm"], pygmentsLexers: ["PerlLexer"],
      lineCommentPrefix: "#"),
    CodeLanguage(
      id: "php", displayName: "PHP", fileExtensions: ["php"], pygmentsLexers: ["PhpLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "powershell", displayName: "PowerShell", fileExtensions: ["ps1", "psm1"],
      pygmentsLexers: ["PowerShellLexer"], lineCommentPrefix: "#"),
    CodeLanguage(
      id: "python", displayName: "Python", fileExtensions: ["py"],
      pygmentsLexers: ["PythonLexer", "Python2Lexer"], lineCommentPrefix: "#"),
    CodeLanguage(
      id: "ruby", displayName: "Ruby", fileExtensions: ["rb"], pygmentsLexers: ["RubyLexer"],
      lineCommentPrefix: "#"),
    CodeLanguage(
      id: "rust", displayName: "Rust", fileExtensions: ["rs"], pygmentsLexers: ["RustLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "scala", displayName: "Scala", fileExtensions: ["scala"], pygmentsLexers: ["ScalaLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "scss", displayName: "SCSS", fileExtensions: ["scss"], pygmentsLexers: ["ScssLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "sql", displayName: "SQL", fileExtensions: ["sql"],
      pygmentsLexers: ["SqlLexer", "PostgresLexer", "MySqlLexer", "TransactSqlLexer"],
      lineCommentPrefix: "--"),
    CodeLanguage(
      id: "swift", displayName: "Swift", fileExtensions: ["swift"], pygmentsLexers: ["SwiftLexer"],
      lineCommentPrefix: "//"),
    CodeLanguage(
      id: "toml", displayName: "TOML", fileExtensions: ["toml"], pygmentsLexers: ["TOMLLexer"],
      lineCommentPrefix: "#"),
    CodeLanguage(
      id: "typescript", displayName: "TypeScript", fileExtensions: ["ts", "tsx"],
      pygmentsLexers: ["TypeScriptLexer"], lineCommentPrefix: "//"),
    CodeLanguage(
      id: "xml", displayName: "XML", fileExtensions: ["xml", "plist", "svg"],
      pygmentsLexers: ["XmlLexer"]),
    CodeLanguage(
      id: "yaml", displayName: "YAML", fileExtensions: ["yml", "yaml"],
      pygmentsLexers: ["YamlLexer"], lineCommentPrefix: "#"),
  ]

  static func language(withID id: String) -> CodeLanguage {
    all.first { $0.id == id } ?? plainText
  }

  static func language(forPygmentsLexer lexer: String) -> CodeLanguage {
    all.first { $0.pygmentsLexers.contains(lexer) } ?? plainText
  }

  static func language(forFileExtension fileExtension: String) -> CodeLanguage? {
    let normalized = fileExtension.lowercased()
    return all.first { $0.fileExtensions.contains(normalized) }
  }
}
