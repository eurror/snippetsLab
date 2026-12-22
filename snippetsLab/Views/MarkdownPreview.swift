import SwiftUI
import WebKit

struct MarkdownPreview: UIViewRepresentable {
  let markdown: String
  let prefersDarkAppearance: Bool

  func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  func makeUIView(context: Context) -> WKWebView {
    let configuration = WKWebViewConfiguration()
    configuration.defaultWebpagePreferences.allowsContentJavaScript = false
    let webView = WKWebView(frame: .zero, configuration: configuration)
    webView.navigationDelegate = context.coordinator
    webView.isOpaque = false
    webView.backgroundColor = .systemBackground
    return webView
  }

  func updateUIView(_ webView: WKWebView, context: Context) {
    context.coordinator.render(markdown, prefersDark: prefersDarkAppearance, in: webView)
  }

  final class Coordinator: NSObject, WKNavigationDelegate {
    private struct Request: Equatable {
      let markdown: String
      let prefersDark: Bool
    }

    private let rendering = LatestTask<Request>()
    private var renderedHTML: String?

    func render(_ markdown: String, prefersDark: Bool, in webView: WKWebView) {
      let request = Request(markdown: markdown, prefersDark: prefersDark)
      rendering.run(for: request) {
        await MarkdownRenderer.renderDocument(for: markdown, prefersDarkAppearance: prefersDark)
      } apply: { [weak self, weak webView] html in
        guard let self, let webView, self.renderedHTML != html else { return }
        self.renderedHTML = html
        webView.loadHTMLString(html, baseURL: nil)
      }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async
      -> WKNavigationActionPolicy
    {
      guard navigationAction.navigationType == .linkActivated,
        let url = navigationAction.request.url
      else {
        return .allow
      }
      await UIApplication.shared.open(url)
      return .cancel
    }
  }
}
