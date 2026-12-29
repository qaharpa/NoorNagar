import SwiftUI
import WebKit
import AVFoundation

struct TownView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> TownController { TownController() }
    func updateUIViewController(_ controller: TownController, context: Context) {}
}

final class TownController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandlerWithReply {
    static let start = URL(string: "noor://town/index.html")!
    private var web: WKWebView!

    override func loadView() {
        let setup = WKWebViewConfiguration()
        setup.setURLSchemeHandler(BundleFiles(), forURLScheme: "noor")
        setup.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "grownUp")
        setup.allowsInlineMediaPlayback = true
        setup.mediaTypesRequiringUserActionForPlayback = []
        #if DEBUG
        // Used by the cloud build to take pictures. Not included in App Store builds.
        if let script = UserDefaults.standard.string(forKey: "demoStart") {
            setup.userContentController.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        if let script = UserDefaults.standard.string(forKey: "demoEnd") {
            setup.userContentController.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        #endif
        web = WKWebView(frame: .zero, configuration: setup)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.isOpaque = false
        web.backgroundColor = UIColor(named: "LaunchSky")
        web.scrollView.backgroundColor = UIColor(named: "LaunchSky")
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.bounces = false
        web.allowsLinkPreview = false
        view = web
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        web.load(URLRequest(url: Self.start))
    }

    /// The page draws under the camera and the home line, but keeps its words and buttons away from them.
    private var told = UIEdgeInsets(top: -1, left: 0, bottom: 0, right: 0)
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        tellEdges()
    }
    private func tellEdges(again: Bool = false) {
        let edges = view.window?.safeAreaInsets ?? view.safeAreaInsets
        guard again || edges != told else { return }
        told = edges
        web.evaluateJavaScript("""
        for (const [k, v] of [['--st', \(edges.top)], ['--sr', \(edges.right)], ['--sb', \(edges.bottom)], ['--sl', \(edges.left)]]) document.documentElement.style.setProperty(k, v + 'px');
        dispatchEvent(new Event('resize'));
        """)
    }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { tellEdges(again: true) }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { tellEdges(again: true) }

    override var prefersHomeIndicatorAutoHidden: Bool { true }

    // MARK: Links that leave the app are for grown-ups

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = action.request.url, url.scheme != "noor", url.scheme != "about", url.scheme != "blob" else { return .allow }
        if action.navigationType == .linkActivated { askGrownUp(thenOpen: url) }
        return .cancel
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url, url.scheme == "https" { askGrownUp(thenOpen: url) }
        return nil
    }

    private func askGrownUp(thenOpen url: URL) {
        web.evaluateJavaScript("document.documentElement.lang") { [weak self] language, _ in
            let words = GateWords.of(language as? String)
            self?.askGrownUp(words, words.leaving) { if $0 { UIApplication.shared.open(url) } }
        }
    }

    /// A sum that a small child can't do yet. It comes before anything that is meant for parents.
    private func askGrownUp(_ words: GateWords, _ question: String, then done: @escaping (Bool) -> Void) {
        guard presentedViewController == nil else { return done(false) }
        let a = Int.random(in: 6...9), b = Int.random(in: 11...19)
        let ask = UIAlertController(title: words.title, message: question + "\n\n\u{2066}\(a) × \(b)\u{2069}", preferredStyle: .alert)
        ask.addTextField { $0.keyboardType = .asciiCapableNumberPad }
        ask.addAction(UIAlertAction(title: words.cancel, style: .cancel) { _ in done(false) })
        ask.addAction(UIAlertAction(title: words.go, style: .default) { _ in
            done(Int(ask.textFields?.first?.text?.trimmingCharacters(in: .whitespaces) ?? "") == a * b)
        })
        present(ask, animated: true)
    }

    /// The page asks this before it uses the microphone or the place.
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping @MainActor (Any?, String?) -> Void) {
        let words = GateWords.of(message.body as? String)
        askGrownUp(words, words.parents) { replyHandler($0, nil) }
    }

    // MARK: The microphone, for a family's own recordings. iOS asks for permission by itself.

    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) {
        decisionHandler(type == .microphone && origin.protocol == "noor" ? .grant : .deny)
    }

    /// iOS can end the page when memory is short. The town is then simply opened again.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.load(URLRequest(url: Self.start)) }
}

/// What the question for grown-ups says.
struct GateWords {
    var title, leaving, parents, cancel, go: String

    static func of(_ language: String?) -> GateWords {
        switch language {
        case "ur": return GateWords(title: "بڑوں کے لیے", leaving: "یہ لنک ایپ سے باہر کھلے گا۔ آگے جانے کے لیے جواب لکھیں۔", parents: "یہ والدین کے لیے ہے۔ آگے جانے کے لیے جواب لکھیں۔", cancel: "واپس", go: "آگے")
        case "ar": return GateWords(title: "للكبار", leaving: "سيُفتح هذا الرابط خارج التطبيق. اكتب الجواب للمتابعة.", parents: "هذا للوالدين. اكتب الجواب للمتابعة.", cancel: "رجوع", go: "متابعة")
        default: return GateWords(title: "For grown-ups", leaving: "This link opens outside the app. Type the answer to go on.", parents: "This is for parents. Type the answer to go on.", cancel: "Go back", go: "Continue")
        }
    }
}
