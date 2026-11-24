import Foundation

struct SyntaxToken: Equatable, Sendable {
    enum Kind: Sendable {
        case keyword
        case string
        case comment
        case number
    }

    let kind: Kind
    let range: NSRange
}

enum SyntaxHighlighter {
    static func tokens(in text: String, language: CodeLanguage) -> [SyntaxToken] {
        guard let grammar = SyntaxGrammar.grammar(forLanguageID: language.id) else { return [] }
        var scanner = Scanner(units: Array(text.utf16), grammar: grammar)
        return scanner.scan()
    }

    private struct Scanner {
        let units: [UInt16]
        let grammar: SyntaxGrammar
        var position = 0
        var tokens: [SyntaxToken] = []

        init(units: [UInt16], grammar: SyntaxGrammar) {
            self.units = units
            self.grammar = grammar
        }

        mutating func scan() -> [SyntaxToken] {
            while position < units.count {
                if let blockComment = grammar.blockComment, matches(blockComment.open, at: position) {
                    consumeBlockComment(closingWith: blockComment.close, openLength: blockComment.open.count)
                } else if grammar.lineComments.contains(where: { matches($0, at: position) }) {
                    consumeLineComment()
                } else if grammar.stringQuotes.contains(units[position]) {
                    consumeString(quote: units[position])
                } else if isIdentifierStart(units[position]) {
                    consumeIdentifier()
                } else if isDigit(units[position]) && !precededByIdentifierCharacter(position) {
                    consumeNumber()
                } else {
                    position += 1
                }
            }
            return tokens
        }

        private func matches(_ marker: [UInt16], at index: Int) -> Bool {
            guard index + marker.count <= units.count else { return false }
            return units[index..<index + marker.count].elementsEqual(marker)
        }

        private mutating func emit(_ kind: SyntaxToken.Kind, from start: Int) {
            tokens.append(SyntaxToken(kind: kind, range: NSRange(location: start, length: position - start)))
        }

        private mutating func consumeBlockComment(closingWith close: [UInt16], openLength: Int) {
            let start = position
            position += openLength
            while position < units.count && !matches(close, at: position) {
                position += 1
            }
            position = min(position + close.count, units.count)
            emit(.comment, from: start)
        }

        private mutating func consumeLineComment() {
            let start = position
            while position < units.count && units[position] != UTF16Unit.newline {
                position += 1
            }
            emit(.comment, from: start)
        }

        private mutating func consumeString(quote: UInt16) {
            let start = position
            position += 1
            let spansLines = quote == UTF16Unit.backtick
            while position < units.count {
                let unit = units[position]
                if unit == UTF16Unit.backslash {
                    position += 2
                    continue
                }
                if unit == UTF16Unit.newline && !spansLines {
                    break
                }
                position += 1
                if unit == quote {
                    break
                }
            }
            position = min(position, units.count)
            emit(.string, from: start)
        }

        private mutating func consumeIdentifier() {
            let start = position
            while position < units.count && isIdentifierPart(units[position]) {
                position += 1
            }
            let word = String(decoding: units[start..<position], as: UTF16.self)
            if grammar.isKeyword(word) {
                emit(.keyword, from: start)
            }
        }

        private mutating func consumeNumber() {
            let start = position
            while position < units.count && (isIdentifierPart(units[position]) || units[position] == UTF16Unit.dot) {
                position += 1
            }
            emit(.number, from: start)
        }

        private func precededByIdentifierCharacter(_ index: Int) -> Bool {
            index > 0 && isIdentifierPart(units[index - 1])
        }

        private func isDigit(_ unit: UInt16) -> Bool {
            (UTF16Unit.zero...UTF16Unit.nine).contains(unit)
        }

        private func isIdentifierStart(_ unit: UInt16) -> Bool {
            (UTF16Unit.lowercaseA...UTF16Unit.lowercaseZ).contains(unit)
                || (UTF16Unit.uppercaseA...UTF16Unit.uppercaseZ).contains(unit)
                || unit == UTF16Unit.underscore
                || unit > 0x7F
        }

        private func isIdentifierPart(_ unit: UInt16) -> Bool {
            isIdentifierStart(unit) || isDigit(unit)
        }
    }
}

private enum UTF16Unit {
    static let newline = unit("\n")
    static let backslash = unit("\\")
    static let backtick = unit("`")
    static let underscore = unit("_")
    static let dot = unit(".")
    static let zero = unit("0")
    static let nine = unit("9")
    static let lowercaseA = unit("a")
    static let lowercaseZ = unit("z")
    static let uppercaseA = unit("A")
    static let uppercaseZ = unit("Z")

    private static func unit(_ scalar: Unicode.Scalar) -> UInt16 {
        UInt16(UInt8(ascii: scalar))
    }
}

struct SyntaxGrammar: Sendable {
    let keywords: Set<String>
    let lineComments: [[UInt16]]
    let blockComment: (open: [UInt16], close: [UInt16])?
    let stringQuotes: Set<UInt16>
    let keywordsAreCaseInsensitive: Bool

    init(
        keywords: [String],
        lineComments: [String] = [],
        blockComment: (String, String)? = nil,
        stringQuotes: String = "\"'",
        keywordsAreCaseInsensitive: Bool = false
    ) {
        self.keywords = Set(keywordsAreCaseInsensitive ? keywords.map { $0.lowercased() } : keywords)
        self.lineComments = lineComments.map { Array($0.utf16) }
        self.blockComment = blockComment.map { (Array($0.0.utf16), Array($0.1.utf16)) }
        self.stringQuotes = Set(stringQuotes.utf16)
        self.keywordsAreCaseInsensitive = keywordsAreCaseInsensitive
    }

    func isKeyword(_ word: String) -> Bool {
        keywords.contains(keywordsAreCaseInsensitive ? word.lowercased() : word)
    }

    static func grammar(forLanguageID id: String) -> SyntaxGrammar? {
        grammars[id]
    }

    private static let cFamilyKeywords = [
        "break", "case", "char", "const", "continue", "default", "do", "double", "else", "enum", "extern",
        "float", "for", "goto", "if", "int", "long", "return", "short", "signed", "sizeof", "static",
        "struct", "switch", "typedef", "union", "unsigned", "void", "volatile", "while", "true", "false", "NULL",
    ]

    private static let grammars: [String: SyntaxGrammar] = [
        "swift": SyntaxGrammar(
            keywords: [
                "actor", "as", "associatedtype", "async", "await", "break", "case", "catch", "class", "continue",
                "default", "defer", "deinit", "do", "else", "enum", "extension", "fallthrough", "false", "fileprivate",
                "final", "for", "func", "guard", "if", "import", "in", "init", "inout", "internal", "is", "let", "nil",
                "open", "operator", "override", "private", "protocol", "public", "repeat", "rethrows", "return", "self",
                "Self", "some", "static", "struct", "subscript", "super", "switch", "throw", "throws", "true", "try",
                "typealias", "var", "where", "while", "any", "mutating", "weak", "lazy",
            ],
            lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\""
        ),
        "c": SyntaxGrammar(keywords: cFamilyKeywords + ["include", "define"], lineComments: ["//"], blockComment: ("/*", "*/")),
        "cpp": SyntaxGrammar(
            keywords: cFamilyKeywords + [
                "auto", "bool", "catch", "class", "constexpr", "delete", "explicit", "friend", "include", "inline",
                "namespace", "new", "nullptr", "operator", "override", "private", "protected", "public", "template",
                "this", "throw", "try", "typename", "using", "virtual",
            ],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "objectivec": SyntaxGrammar(
            keywords: cFamilyKeywords + ["id", "self", "super", "nil", "YES", "NO", "import", "interface", "implementation", "end", "property", "nonatomic", "strong", "weak"],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "csharp": SyntaxGrammar(
            keywords: [
                "abstract", "async", "await", "bool", "break", "case", "catch", "class", "const", "continue", "default",
                "do", "else", "enum", "false", "finally", "for", "foreach", "if", "in", "int", "interface", "internal",
                "is", "namespace", "new", "null", "override", "private", "protected", "public", "readonly", "return",
                "static", "string", "struct", "switch", "this", "throw", "true", "try", "using", "var", "virtual", "void", "while",
            ],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "java": SyntaxGrammar(
            keywords: [
                "abstract", "boolean", "break", "case", "catch", "class", "continue", "default", "do", "else", "enum",
                "extends", "false", "final", "finally", "for", "if", "implements", "import", "instanceof", "int",
                "interface", "new", "null", "package", "private", "protected", "public", "return", "static", "super",
                "switch", "this", "throw", "throws", "true", "try", "var", "void", "while",
            ],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "kotlin": SyntaxGrammar(
            keywords: [
                "as", "break", "class", "continue", "data", "do", "else", "false", "for", "fun", "if", "import", "in",
                "interface", "is", "null", "object", "override", "package", "private", "return", "sealed", "super",
                "this", "throw", "true", "try", "val", "var", "when", "while", "suspend",
            ],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "scala": SyntaxGrammar(
            keywords: ["case", "class", "def", "else", "extends", "false", "for", "if", "import", "match", "new", "null", "object", "override", "package", "return", "trait", "true", "val", "var", "while", "with", "yield"],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "groovy": SyntaxGrammar(
            keywords: ["def", "class", "else", "false", "for", "if", "import", "in", "new", "null", "return", "true", "while"],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "dart": SyntaxGrammar(
            keywords: ["async", "await", "break", "case", "class", "const", "else", "extends", "false", "final", "for", "if", "import", "late", "new", "null", "return", "required", "super", "switch", "this", "true", "var", "void", "while"],
            lineComments: ["//"], blockComment: ("/*", "*/")
        ),
        "javascript": SyntaxGrammar(
            keywords: javaScriptKeywords,
            lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\"'`"
        ),
        "typescript": SyntaxGrammar(
            keywords: javaScriptKeywords + ["interface", "type", "enum", "implements", "private", "public", "readonly", "namespace", "declare", "as"],
            lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\"'`"
        ),
        "go": SyntaxGrammar(
            keywords: [
                "break", "case", "chan", "const", "continue", "default", "defer", "else", "fallthrough", "false", "for",
                "func", "go", "goto", "if", "import", "interface", "map", "nil", "package", "range", "return", "select",
                "struct", "switch", "true", "type", "var",
            ],
            lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\"'`"
        ),
        "rust": SyntaxGrammar(
            keywords: [
                "as", "async", "await", "break", "const", "continue", "crate", "else", "enum", "false", "fn", "for",
                "if", "impl", "in", "let", "loop", "match", "mod", "move", "mut", "pub", "ref", "return", "self", "Self",
                "static", "struct", "super", "trait", "true", "type", "unsafe", "use", "where", "while",
            ],
            lineComments: ["//"], blockComment: ("/*", "*/"), stringQuotes: "\""
        ),
        "python": SyntaxGrammar(
            keywords: [
                "and", "as", "assert", "async", "await", "break", "class", "continue", "def", "del", "elif", "else",
                "except", "False", "finally", "for", "from", "global", "if", "import", "in", "is", "lambda", "None",
                "nonlocal", "not", "or", "pass", "raise", "return", "True", "try", "while", "with", "yield", "self",
            ],
            lineComments: ["#"]
        ),
        "ruby": SyntaxGrammar(
            keywords: ["begin", "class", "def", "do", "else", "elsif", "end", "ensure", "false", "if", "module", "nil", "require", "rescue", "return", "self", "true", "unless", "until", "while", "yield"],
            lineComments: ["#"]
        ),
        "php": SyntaxGrammar(
            keywords: ["array", "class", "echo", "else", "elseif", "false", "foreach", "function", "if", "new", "null", "private", "protected", "public", "return", "static", "true", "use", "namespace", "while"],
            lineComments: ["//", "#"], blockComment: ("/*", "*/")
        ),
        "perl": SyntaxGrammar(
            keywords: ["my", "our", "sub", "if", "elsif", "else", "unless", "while", "for", "foreach", "return", "use", "print"],
            lineComments: ["#"]
        ),
        "lua": SyntaxGrammar(
            keywords: ["and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while"],
            lineComments: ["--"]
        ),
        "bash": SyntaxGrammar(
            keywords: [
                "if", "then", "else", "elif", "fi", "for", "in", "do", "done", "while", "until", "case", "esac",
                "function", "return", "export", "local", "readonly", "echo", "exit", "source", "cd", "set", "unset",
            ],
            lineComments: ["#"]
        ),
        "powershell": SyntaxGrammar(
            keywords: ["begin", "break", "catch", "continue", "else", "elseif", "end", "exit", "foreach", "function", "if", "param", "process", "return", "switch", "throw", "try", "while"],
            lineComments: ["#"], blockComment: ("<#", "#>"), keywordsAreCaseInsensitive: true
        ),
        "sql": SyntaxGrammar(
            keywords: [
                "select", "from", "where", "insert", "into", "values", "update", "set", "delete", "create", "table",
                "drop", "alter", "index", "join", "left", "right", "inner", "outer", "on", "group", "by", "order",
                "having", "limit", "offset", "and", "or", "not", "null", "is", "as", "distinct", "union", "primary",
                "key", "foreign", "references", "default", "case", "when", "then", "else", "end", "in", "like",
            ],
            lineComments: ["--"], blockComment: ("/*", "*/"), keywordsAreCaseInsensitive: true
        ),
        "json": SyntaxGrammar(keywords: ["true", "false", "null"], stringQuotes: "\""),
        "yaml": SyntaxGrammar(keywords: ["true", "false", "null", "yes", "no"], lineComments: ["#"]),
        "toml": SyntaxGrammar(keywords: ["true", "false"], lineComments: ["#"]),
        "ini": SyntaxGrammar(keywords: ["true", "false"], lineComments: [";", "#"]),
        "dockerfile": SyntaxGrammar(
            keywords: ["FROM", "RUN", "CMD", "LABEL", "EXPOSE", "ENV", "ADD", "COPY", "ENTRYPOINT", "VOLUME", "USER", "WORKDIR", "ARG", "AS"],
            lineComments: ["#"], keywordsAreCaseInsensitive: true
        ),
        "makefile": SyntaxGrammar(keywords: ["ifeq", "ifneq", "else", "endif", "include", "define", "endef"], lineComments: ["#"]),
        "graphql": SyntaxGrammar(keywords: ["query", "mutation", "subscription", "fragment", "on", "type", "input", "enum", "interface", "schema", "true", "false", "null"], lineComments: ["#"], stringQuotes: "\""),
        "css": SyntaxGrammar(keywords: ["important", "media", "import"], blockComment: ("/*", "*/")),
        "scss": SyntaxGrammar(keywords: ["important", "media", "import", "mixin", "include", "extend"], lineComments: ["//"], blockComment: ("/*", "*/")),
        "html": SyntaxGrammar(keywords: [], blockComment: ("<!--", "-->")),
        "xml": SyntaxGrammar(keywords: [], blockComment: ("<!--", "-->")),
    ]

    private static let javaScriptKeywords = [
        "async", "await", "break", "case", "catch", "class", "const", "continue", "default", "delete", "do", "else",
        "export", "extends", "false", "finally", "for", "from", "function", "if", "import", "in", "instanceof", "let",
        "new", "null", "of", "return", "static", "super", "switch", "this", "throw", "true", "try", "typeof",
        "undefined", "var", "void", "while", "yield",
    ]
}
