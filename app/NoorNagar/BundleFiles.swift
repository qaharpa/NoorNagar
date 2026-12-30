import Foundation
import WebKit

/// Gives the page its own files, straight from inside the app. Sound needs parts of a file at a time, so ranges are answered too.
final class BundleFiles: NSObject, WKURLSchemeHandler {
    private let root = Bundle.main.resourceURL!.appendingPathComponent("web", isDirectory: true).standardizedFileURL
    private static let kinds = [
        "html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "css": "text/css; charset=utf-8", "json": "application/json; charset=utf-8", "webmanifest": "application/manifest+json",
        "webp": "image/webp", "png": "image/png", "jpg": "image/jpeg", "svg": "image/svg+xml",
        "mp3": "audio/mpeg", "m4a": "audio/mp4", "ogg": "audio/ogg", "wav": "audio/wav", "woff2": "font/woff2", "txt": "text/plain; charset=utf-8"
    ]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return task.didFailWithError(URLError(.badURL)) }
        let path = url.path.isEmpty || url.path == "/" ? "/index.html" : url.path
        let file = root.appendingPathComponent(String(path.dropFirst())).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file, options: .mappedIfSafe) else {
            return answer(task, url, 404, ["Content-Length": "0"], Data())
        }
        var headers = ["Content-Type": Self.kinds[file.pathExtension.lowercased()] ?? "application/octet-stream", "Accept-Ranges": "bytes", "Cache-Control": "no-cache", "Access-Control-Allow-Origin": "*"]
        if let range = Self.range(task.request.value(forHTTPHeaderField: "Range"), size: data.count) {
            headers["Content-Range"] = "bytes \(range.lowerBound)-\(range.upperBound - 1)/\(data.count)"
            headers["Content-Length"] = "\(range.count)"
            answer(task, url, 206, headers, data.subdata(in: range))
        } else {
            headers["Content-Length"] = "\(data.count)"
            answer(task, url, 200, headers, data)
        }
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private func answer(_ task: WKURLSchemeTask, _ url: URL, _ status: Int, _ headers: [String: String], _ data: Data) {
        task.didReceive(HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(data)
        task.didFinish()
    }

    /// "bytes=0-1", "bytes=500-" or "bytes=-200".
    static func range(_ header: String?, size: Int) -> Range<Int>? {
        guard size > 0, let header, header.hasPrefix("bytes=") else { return nil }
        let parts = header.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        if parts[0].isEmpty { return Int(parts[1]).map { max(0, size - $0)..<size } }
        guard let first = Int(parts[0]), first < size else { return nil }
        return first..<min(size, max(first, Int(parts[1]) ?? size - 1) + 1)
    }
}
