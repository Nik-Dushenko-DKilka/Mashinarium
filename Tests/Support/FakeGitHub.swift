import Foundation

/// Answers every request of the app, so tests never reach the network.
final class FakeGitHub: URLProtocol, @unchecked Sendable {
    struct Reply {
        var status = 200
        var body = Data()
        var error: URLError?
        /// A held reply arrives only after `releaseHeld()`.
        var isHeld = false

        static func json(_ object: Any, status: Int = 200) -> Reply {
            Reply(status: status, body: try! JSONSerialization.data(withJSONObject: object))
        }
        static func text(_ text: String) -> Reply { Reply(body: Data(text.utf8)) }
        static func status(_ status: Int) -> Reply { Reply(status: status) }
        static let offline = Reply(error: URLError(.notConnectedToInternet))

        var held: Reply { var copy = self; copy.isHeld = true; return copy }
    }

    private static let lock = NSLock()
    private static var handler: (URL) -> Reply = { _ in .offline }
    private static var log: [URLRequest] = []
    private static var waiting: [() -> Void] = []

    static func reset() {
        lock.withLock {
            handler = { _ in .offline }; log = []; waiting = []
        }
    }

    static func answer(_ handler: @escaping (URL) -> Reply) { lock.withLock { self.handler = handler } }

    static func releaseHeld() {
        let replies = lock.withLock {
            defer { waiting = [] }; return waiting
        }
        replies.forEach { $0() }
    }

    /// Requests for data; pictures are left out.
    static var requests: [URLRequest] {
        lock.withLock { log }.filter { ["api.github.com", "raw.githubusercontent.com"].contains($0.url?.host()) }
    }
    static var allURLs: [String] { lock.withLock { log }.compactMap { $0.url?.absoluteString } }

    static func requests(to path: String) -> [URLRequest] { requests.filter { $0.url?.path() == path } }

    // MARK: URLProtocol

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    private var isStopped = false
    override func stopLoading() { isStopped = true }

    override func startLoading() {
        let url = request.url!
        let reply = Self.lock.withLock {
            Self.log.append(request); return Self.handler(url)
        }
        guard reply.isHeld else { return send(reply, url) }
        let thread = Thread.current
        Self.lock.withLock {
            Self.waiting.append { [self] in
                perform(
                    #selector(run(_:)), on: thread, with: Work { [self] in if !isStopped { send(reply, url) } },
                    waitUntilDone: false)
            }
        }
    }

    private final class Work: NSObject {
        let body: () -> Void
        init(_ body: @escaping () -> Void) { self.body = body }
    }
    @objc private func run(_ work: Any) { (work as! Work).body() }

    private func send(_ reply: Reply, _ url: URL) {
        if let error = reply.error { client?.urlProtocol(self, didFailWithError: error); return }
        let response = HTTPURLResponse(url: url, statusCode: reply.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }
}

extension URL {
    func queryValue(_ name: String) -> String? {
        URLComponents(url: self, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == name }?.value
    }
}
