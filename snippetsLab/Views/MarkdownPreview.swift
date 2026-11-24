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
        let html = MarkdownRenderer.htmlDocument(for: markdown, prefersDarkAppearance: prefersDarkAppearance)
        guard context.coordinator.renderedHTML != html else { return }
        context.coordinator.renderedHTML = html
        webView.loadHTMLString(html, baseURL: nil)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var renderedHTML: String?

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url else {
                return .allow
            }
            await UIApplication.shared.open(url)
            return .cancel
        }
    }
}
