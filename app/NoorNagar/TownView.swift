import SwiftUI
import WebKit
import AVFoundation

struct TownView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> TownController { TownController() }
    func updateUIViewController(_ controller: TownController, context: Context) {}
}

final class TownController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    static let start = URL(string: "noor://town/index.html")!
    private var web: WKWebView!

    override func loadView() {
        let setup = WKWebViewConfiguration()
        setup.setURLSchemeHandler(BundleFiles(), forURLScheme: "noor")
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
        guard presentedViewController == nil else { return }
        web.evaluateJavaScript("document.documentElement.lang") { [weak self] language, _ in
            guard let self else { return }
            let words = GateWords.of(language as? String)
            let a = Int.random(in: 6...9), b = Int.random(in: 11...19)
            let ask = UIAlertController(title: words.title, message: String(format: words.question, "\(a) × \(b)"), preferredStyle: .alert)
            ask.addTextField { $0.keyboardType = .asciiCapableNumberPad }
            ask.addAction(UIAlertAction(title: words.cancel, style: .cancel))
            ask.addAction(UIAlertAction(title: words.open, style: .default) { _ in
                if Int(ask.textFields?.first?.text?.trimmingCharacters(in: .whitespaces) ?? "") == a * b { UIApplication.shared.open(url) }
            })
            self.present(ask, animated: true)
        }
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
    var title, question, cancel, open: String

    static func of(_ language: String?) -> GateWords {
        switch language {
        case "ur": return GateWords(title: "بڑوں کے لیے", question: "یہ لنک ایپ سے باہر کھلے گا۔ آگے جانے کے لیے جواب لکھیں: %@", cancel: "واپس", open: "کھولیں")
        case "ar": return GateWords(title: "للكبار", question: "سيُفتح هذا الرابط خارج التطبيق. للمتابعة اكتب الجواب: %@", cancel: "رجوع", open: "فتح")
        default: return GateWords(title: "For grown-ups", question: "This link opens outside the app. To go on, type the answer: %@", cancel: "Go back", open: "Open")
        }
    }
}
