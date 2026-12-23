import SwiftUI
import WebKit

struct WebView: NSViewRepresentable {
    let page: WebPage

    func makeNSView(context: Context) -> WKWebView { page.webView }
    func updateNSView(_ view: WKWebView, context: Context) {}
}
