import AppKit
import WebKit

/// Owns the web view: GitHub pages stay in the app, everything else goes to the browser.
@MainActor
final class WebPage: NSObject, ObservableObject {
    @Published private(set) var isLoading = false
    @Published private(set) var hasFailed = false

    let webView = WKWebView()
    private let startURL: URL

    /// The page currently shown, which may differ from the one first opened.
    var currentURL: URL { webView.url ?? startURL }

    init(url: URL) {
        startURL = url
        super.init()
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.appearance = NSAppearance(named: .darkAqua) // GitHub follows it with its dark theme
        load()
    }

    func load() {
        hasFailed = false
        isLoading = true
        webView.load(URLRequest(url: currentURL))
    }

    private func staysInApp(_ url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host() else { return false }
        return host == "github.com" || host.hasSuffix(".github.com")
    }

    private func openInBrowser(_ url: URL) {
        guard ["https", "http", "mailto"].contains(url.scheme) else { return }
        NSWorkspace.shared.open(url)
    }

    private func finish(with error: Error) {
        isLoading = false
        let error = error as NSError
        let isCancelled = error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled
        let isRedirectedToBrowser = error.domain == "WebKitErrorDomain" && error.code == 102
        hasFailed = !isCancelled && !isRedirectedToBrowser
    }
}

extension WebPage: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard action.navigationType == .linkActivated, let url = action.request.url,
              !staysInApp(url) else { return .allow }
        openInBrowser(url)
        return .cancel
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        if response.canShowMIMEType { return .allow }
        if let url = response.response.url { openInBrowser(url) } // downloads
        return .cancel
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        hasFailed = false
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { isLoading = false }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finish(with: error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finish(with: error)
    }
}

extension WebPage: WKUIDelegate {
    /// Links that ask for a new window open in place instead.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url {
            if staysInApp(url) { webView.load(action.request) } else { openInBrowser(url) }
        }
        return nil
    }
}
