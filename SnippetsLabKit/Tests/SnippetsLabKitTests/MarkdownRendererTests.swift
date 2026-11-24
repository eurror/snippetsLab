import Testing
@testable import SnippetsLabKit

struct MarkdownRendererTests {
    private func render(_ markdown: String) -> String {
        MarkdownRenderer.htmlBody(for: markdown)
    }

    @Test func rendersHeadingsAndParagraphs() {
        #expect(render("# Title\n\nFirst line\nsecond line\n\n### Small") ==
            "<h1>Title</h1>\n<p>First line\nsecond line</p>\n<h3>Small</h3>")
    }

    @Test func rendersInlineFormattingAndEscapesHTML() {
        #expect(render("**bold** *it* `a<b` [site](https://example.com) <script>") ==
            "<p><strong>bold</strong> <em>it</em> <code>a&lt;b</code> <a href=\"https://example.com\">site</a> &lt;script&gt;</p>")
    }

    @Test func rendersListsAndTaskItems() {
        #expect(render("- one\n- [x] done\n- [ ] todo\n\n1. first\n2. second") ==
            "<ul>\n<li>one</li>\n<li><input type=\"checkbox\" disabled checked> done</li>\n<li><input type=\"checkbox\" disabled> todo</li>\n</ul>\n<ol>\n<li>first</li>\n<li>second</li>\n</ol>")
    }

    @Test func rendersBlockquoteAndRule() {
        #expect(render("> quoted *text*\n\n---") == "<blockquote><p>quoted <em>text</em></p></blockquote>\n<hr>")
    }

    @Test func rendersFencedCodeWithHighlighting() {
        #expect(render("```swift\nlet x = \"<a>\"\n```") ==
            "<pre><code class=\"language-swift\"><span class=\"tok-keyword\">let</span> x = <span class=\"tok-string\">&quot;&lt;a&gt;&quot;</span></code></pre>")
    }

    @Test func rendersPipeTables() {
        #expect(render("| Key | Value |\n| --- | --- |\n| a | `1` |") ==
            "<table>\n<thead><tr><th>Key</th><th>Value</th></tr></thead>\n<tbody>\n<tr><td>a</td><td><code>1</code></td></tr>\n</tbody>\n</table>")
    }

    @Test func ignoresUnsafeLinkSchemes() {
        #expect(render("[x](javascript:alert(1))") == "<p>x</p>")
    }
}
