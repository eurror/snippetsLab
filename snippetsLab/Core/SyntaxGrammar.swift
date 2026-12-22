import Foundation

nonisolated struct SyntaxGrammar: Sendable {
  private let keywords: Set<String>
  private let longestKeyword: Int
  let lineComments: [[UInt16]]
  let blockComment: (open: [UInt16], close: [UInt16])?
  let stringQuotes: [UInt16]
  private let keywordsAreCaseInsensitive: Bool

  private init(
    keywords: [String],
    lineComments: [String] = [],
    blockComment: (String, String)? = nil,
    stringQuotes: String = "\"'",
    keywordsAreCaseInsensitive: Bool = false
  ) {
    self.keywords = Set(keywordsAreCaseInsensitive ? keywords.map { $0.lowercased() } : keywords)
    self.longestKeyword = keywords.lazy.map(\.utf16.count).max() ?? 0
    self.lineComments = lineComments.map { Array($0.utf16) }
    self.blockComment = blockComment.map { (Array($0.0.utf16), Array($0.1.utf16)) }
    self.stringQuotes = Array(stringQuotes.utf16)
    self.keywordsAreCaseInsensitive = keywordsAreCaseInsensitive
  }

  func isKeyword(_ units: ArraySlice<UInt16>) -> Bool {
    guard units.count <= longestKeyword else { return false }
    let word = String(decoding: units, as: UTF16.self)
    return keywords.contains(keywordsAreCaseInsensitive ? word.lowercased() : word)
  }

  static func grammar(forLanguageID id: String) -> SyntaxGrammar? {
    grammars[id]
  }

  private static let cFamilyKeywords = [
    "break", "case", "char", "const", "continue", "default", "do", "double", "else", "enum",
    "extern",
    "float", "for", "goto", "if", "int", "long", "return", "short", "signed", "sizeof", "static",
    "struct", "switch", "typedef", "union", "unsigned", "void", "volatile", "while", "true",
    "false", "NULL",
  ]

  private static let grammars: [String: SyntaxGrammar] = [
    "swift": SyntaxGrammar(
      keywords: [
        "actor", "as", "associatedtype", "async", "await", "break", "case", "catch", "class",
        "continue",
        "default", "defer", "deinit", "do", "else", "enum", "extension", "fallthrough", "false",
        "fileprivate",
        "final", "for", "func", "guard", "if", "import", "in", "init", "inout", "internal", "is",
        "let", "nil",
        "open", "operator", "override", "private", "protocol", "public", "repeat", "rethrows",
        "return", "self",
        "Self", "some", "static", "struct", "subscript", "super", "switch", "throw", "throws",
        "true", "try",
        "typealias", "var", "where", "while", "any", "mutating", "weak", "lazy",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\""
    ),
    "c": SyntaxGrammar(
      keywords: cFamilyKeywords + ["include", "define"], lineComments: ["//"],
      blockComment: ("/*", "*/")),
    "cpp": SyntaxGrammar(
      keywords: cFamilyKeywords + [
        "auto", "bool", "catch", "class", "constexpr", "delete", "explicit", "friend", "include",
        "inline",
        "namespace", "new", "nullptr", "operator", "override", "private", "protected", "public",
        "template",
        "this", "throw", "try", "typename", "using", "virtual",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "objectivec": SyntaxGrammar(
      keywords: cFamilyKeywords + [
        "id", "self", "super", "nil", "YES", "NO", "import", "interface", "implementation", "end",
        "property", "nonatomic", "strong", "weak",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "csharp": SyntaxGrammar(
      keywords: [
        "abstract", "async", "await", "bool", "break", "case", "catch", "class", "const",
        "continue", "default",
        "do", "else", "enum", "false", "finally", "for", "foreach", "if", "in", "int", "interface",
        "internal",
        "is", "namespace", "new", "null", "override", "private", "protected", "public", "readonly",
        "return",
        "static", "string", "struct", "switch", "this", "throw", "true", "try", "using", "var",
        "virtual", "void", "while",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "java": SyntaxGrammar(
      keywords: [
        "abstract", "boolean", "break", "case", "catch", "class", "continue", "default", "do",
        "else", "enum",
        "extends", "false", "final", "finally", "for", "if", "implements", "import", "instanceof",
        "int",
        "interface", "new", "null", "package", "private", "protected", "public", "return", "static",
        "super",
        "switch", "this", "throw", "throws", "true", "try", "var", "void", "while",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "kotlin": SyntaxGrammar(
      keywords: [
        "as", "break", "class", "continue", "data", "do", "else", "false", "for", "fun", "if",
        "import", "in",
        "interface", "is", "null", "object", "override", "package", "private", "return", "sealed",
        "super",
        "this", "throw", "true", "try", "val", "var", "when", "while", "suspend",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "scala": SyntaxGrammar(
      keywords: [
        "case", "class", "def", "else", "extends", "false", "for", "if", "import", "match", "new",
        "null", "object", "override", "package", "return", "trait", "true", "val", "var", "while",
        "with", "yield",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "groovy": SyntaxGrammar(
      keywords: [
        "def", "class", "else", "false", "for", "if", "import", "in", "new", "null", "return",
        "true", "while",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "dart": SyntaxGrammar(
      keywords: [
        "async", "await", "break", "case", "class", "const", "else", "extends", "false", "final",
        "for", "if", "import", "late", "new", "null", "return", "required", "super", "switch",
        "this", "true", "var", "void", "while",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/")
    ),
    "javascript": SyntaxGrammar(
      keywords: javaScriptKeywords,
      lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\"'`"
    ),
    "typescript": SyntaxGrammar(
      keywords: javaScriptKeywords + [
        "interface", "type", "enum", "implements", "private", "public", "readonly", "namespace",
        "declare", "as",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\"'`"
    ),
    "go": SyntaxGrammar(
      keywords: [
        "break", "case", "chan", "const", "continue", "default", "defer", "else", "fallthrough",
        "false", "for",
        "func", "go", "goto", "if", "import", "interface", "map", "nil", "package", "range",
        "return", "select",
        "struct", "switch", "true", "type", "var",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\"'`"
    ),
    "rust": SyntaxGrammar(
      keywords: [
        "as", "async", "await", "break", "const", "continue", "crate", "else", "enum", "false",
        "fn", "for",
        "if", "impl", "in", "let", "loop", "match", "mod", "move", "mut", "pub", "ref", "return",
        "self", "Self",
        "static", "struct", "super", "trait", "true", "type", "unsafe", "use", "where", "while",
      ],
      lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\""
    ),
    "python": SyntaxGrammar(
      keywords: [
        "and", "as", "assert", "async", "await", "break", "class", "continue", "def", "del", "elif",
        "else",
        "except", "False", "finally", "for", "from", "global", "if", "import", "in", "is", "lambda",
        "None",
        "nonlocal", "not", "or", "pass", "raise", "return", "True", "try", "while", "with", "yield",
        "self",
      ],
      lineComments: ["#"]
    ),
    "ruby": SyntaxGrammar(
      keywords: [
        "begin", "class", "def", "do", "else", "elsif", "end", "ensure", "false", "if", "module",
        "nil", "require", "rescue", "return", "self", "true", "unless", "until", "while", "yield",
      ],
      lineComments: ["#"]
    ),
    "php": SyntaxGrammar(
      keywords: [
        "array", "class", "echo", "else", "elseif", "false", "foreach", "function", "if", "new",
        "null", "private", "protected", "public", "return", "static", "true", "use", "namespace",
        "while",
      ],
      lineComments: ["//", "#"], blockComment: ("/*", "*/")
    ),
    "perl": SyntaxGrammar(
      keywords: [
        "my", "our", "sub", "if", "elsif", "else", "unless", "while", "for", "foreach", "return",
        "use", "print",
      ],
      lineComments: ["#"]
    ),
    "lua": SyntaxGrammar(
      keywords: [
        "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in",
        "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while",
      ],
      lineComments: ["--"]
    ),
    "bash": SyntaxGrammar(
      keywords: [
        "if", "then", "else", "elif", "fi", "for", "in", "do", "done", "while", "until", "case",
        "esac",
        "function", "return", "export", "local", "readonly", "echo", "exit", "source", "cd", "set",
        "unset",
      ],
      lineComments: ["#"]
    ),
    "powershell": SyntaxGrammar(
      keywords: [
        "begin", "break", "catch", "continue", "else", "elseif", "end", "exit", "foreach",
        "function", "if", "param", "process", "return", "switch", "throw", "try", "while",
      ],
      lineComments: ["#"], blockComment: ("<#", "#>"), keywordsAreCaseInsensitive: true
    ),
    "sql": SyntaxGrammar(
      keywords: [
        "select", "from", "where", "insert", "into", "values", "update", "set", "delete", "create",
        "table",
        "drop", "alter", "index", "join", "left", "right", "inner", "outer", "on", "group", "by",
        "order",
        "having", "limit", "offset", "and", "or", "not", "null", "is", "as", "distinct", "union",
        "primary",
        "key", "foreign", "references", "default", "case", "when", "then", "else", "end", "in",
        "like",
      ],
      lineComments: ["--"], blockComment: ("/*", "*/"), keywordsAreCaseInsensitive: true
    ),
    "json": SyntaxGrammar(keywords: ["true", "false", "null"], stringQuotes: "\""),
    "yaml": SyntaxGrammar(keywords: ["true", "false", "null", "yes", "no"], lineComments: ["#"]),
    "toml": SyntaxGrammar(keywords: ["true", "false"], lineComments: ["#"]),
    "ini": SyntaxGrammar(keywords: ["true", "false"], lineComments: [";", "#"]),
    "dockerfile": SyntaxGrammar(
      keywords: [
        "FROM", "RUN", "CMD", "LABEL", "EXPOSE", "ENV", "ADD", "COPY", "ENTRYPOINT", "VOLUME",
        "USER", "WORKDIR", "ARG", "AS",
      ],
      lineComments: ["#"], keywordsAreCaseInsensitive: true
    ),
    "makefile": SyntaxGrammar(
      keywords: ["ifeq", "ifneq", "else", "endif", "include", "define", "endef"],
      lineComments: ["#"]),
    "graphql": SyntaxGrammar(
      keywords: [
        "query", "mutation", "subscription", "fragment", "on", "type", "input", "enum", "interface",
        "schema", "true", "false", "null",
      ], lineComments: ["#"], stringQuotes: "\""),
    "css": SyntaxGrammar(keywords: ["important", "media", "import"], blockComment: ("/*", "*/")),
    "scss": SyntaxGrammar(
      keywords: ["important", "media", "import", "mixin", "include", "extend"],
      lineComments: ["//"], blockComment: ("/*", "*/")),
    "html": SyntaxGrammar(keywords: [], blockComment: ("<!--", "-->")),
    "xml": SyntaxGrammar(keywords: [], blockComment: ("<!--", "-->")),
  ]

  private static let javaScriptKeywords = [
    "async", "await", "break", "case", "catch", "class", "const", "continue", "default", "delete",
    "do", "else",
    "export", "extends", "false", "finally", "for", "from", "function", "if", "import", "in",
    "instanceof", "let",
    "new", "null", "of", "return", "static", "super", "switch", "this", "throw", "true", "try",
    "typeof",
    "undefined", "var", "void", "while", "yield",
  ]
}
