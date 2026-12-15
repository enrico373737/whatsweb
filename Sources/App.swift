import SwiftUI
import WebKit

@main
struct WhatsWebApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @StateObject private var model = WebModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            WebViewContainer(model: model)
                .ignoresSafeArea(edges: .bottom)
            if model.loading {
                ProgressView()
                    .scaleEffect(1.4)
                    .tint(.green)
            }
            VStack {
                HStack(spacing: 14) {
                    Button(action: { model.goHome() }) {
                        Image(systemName: "house.fill")
                    }
                    Button(action: { model.reload() }) {
                        Image(systemName: "arrow.clockwise")
                    }
                    Spacer()
                    if model.offline {
                        Text("Riconnessione…")
                            .font(.footnote)
                            .foregroundColor(.yellow)
                    }
                    Spacer()
                    Button(action: { model.desktopMode.toggle() }) {
                        Image(systemName: model.desktopMode ? "desktopcomputer" : "iphone")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial)
                Spacer()
            }
        }
        .onAppear { model.load() }
    }
}

final class WebModel: ObservableObject {
    @Published var loading = true
    @Published var offline = false
    @Published var desktopMode = true
    weak var webView: WKWebView?

    static let desktopUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Safari/605.1.15"
    static let mobileUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1"

    func load() {
        guard let webView = webView else { return }
        webView.customUserAgent = desktopMode ? Self.desktopUA : Self.mobileUA
        if webView.url == nil {
            webView.load(URLRequest(url: URL(string: "https://web.whatsapp.com")!))
        }
    }

    func goHome() {
        guard let webView = webView else { return }
        webView.load(URLRequest(url: URL(string: "https://web.whatsapp.com")!))
    }

    func reload() {
        webView?.reload()
    }
}

struct WebViewContainer: UIViewRepresentable {
    @ObservedObject var model: WebModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.allowsInlineMediaPlayback = true
        config.websiteDataStore = .default()
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.uiDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = true
        wv.customUserAgent = WebModel.desktopUA
        wv.scrollView.keyboardDismissMode = .interactive
        model.webView = wv
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        let ua = model.desktopMode ? WebModel.desktopUA : WebModel.mobileUA
        if uiView.customUserAgent != ua {
            uiView.customUserAgent = ua
            uiView.reload()
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let model: WebModel
        init(model: WebModel) { self.model = model }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            model.loading = true
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            model.loading = false
            model.offline = false
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            model.loading = false
            model.offline = true
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            model.loading = false
            model.offline = true
        }
        // apre i link target=_blank nella stessa webview
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }
    }
}
