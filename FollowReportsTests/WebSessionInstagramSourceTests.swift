import Foundation
import Network
import Synchronization
import Testing
import WebKit

@testable import FollowReports

/// One at a time: each page starts a browser process, and on a busy CI machine
/// enough of them at once keep a page from loading before WebKit gives up.
@MainActor
@Suite(.serialized) struct WebSessionInstagramSourceTests {
    @Test func readsTheAccountFromItsProfileAndThenAList() async throws {
        let site = FakeSite(answers: [
            "/": #"<script type="application/json">{"viewer":{"id":"7","username":"ana"}}</script>"#,
            "/ana/": """
            <script type="application/json">
            {"user":{"pk":"7","username":"ana","follower_count":2,"following_count":1}}
            </script>
            """,
            "/api/v1/friendships/7/followers/": #"{"users":[{"pk":"8","username":"bia"}],"next_max_id":"p2"}"#,
        ])
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.urlSchemeHandlers[try #require(URLScheme("fake-site"))] = site
        let source = WebSessionInstagramSource(
            home: try #require(URL(string: "fake-site://www.instagram.com/")),
            configuration: configuration
        )

        let account = try await source.account(id: "7")
        #expect(account.username == "ana")
        #expect(account.followerCount == 2)
        let page = try await source.page(of: .followers, accountID: "7", after: nil)
        #expect(page.profiles.map(\.username) == ["bia"])
        #expect(page.nextCursor == "p2")
        #expect(site.requested.withLock { $0 } == ["/", "/ana/", "/api/v1/friendships/7/followers/"])
        await source.endReading()
    }

    /// A list the browser had kept would be answered from its cache the second time.
    @Test func listsAreNeverLeftInTheBrowsersCache() async throws {
        let list = "/api/v1/friendships/7/followers/"
        let server = try await LocalServer(answers: [
            "/": "<html></html>", list: #"{"users":[{"pk":"8","username":"bia"}]}"#,
        ])
        defer { server.stop() }
        var configuration = WebPage.Configuration()
        // On disk, because one in memory caches nothing and would prove nothing. Always the
        // same one, so that runs do not pile up in the simulator.
        let storeID = try #require(UUID(uuidString: "5E1F0C7A-3B0D-4C56-9E0B-0F1E2D3C4B5A"))
        configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: storeID)
        let source = WebSessionInstagramSource(home: server.home, configuration: configuration)
        for _ in 0..<2 { _ = try await source.page(of: .followers, accountID: "7", after: nil) }
        #expect(server.requested.count(of: list) == 2)
    }
}

/// `Mutex` cannot be captured by the listener's closures; a class that holds one can.
private final class Requests: Sendable {
    private let paths = Mutex<[String]>([])
    func add(_ path: String) { paths.withLock { $0.append(path) } }
    func count(of path: String) -> Int { paths.withLock { $0.count { $0 == path } } }
}

/// Answers on this machine over HTTP: WebKit caches nothing from a scheme of its own.
private final class LocalServer: Sendable {
    let home: URL
    let requested: Requests
    private let listener: NWListener

    init(answers: [String: String]) async throws {
        let listener = try NWListener(using: .tcp, on: .any)
        let requested = Requests()
        listener.newConnectionHandler = { connection in
            connection.start(queue: .global())
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { data, _, _, _ in
                let target =
                    String(decoding: data ?? Data(), as: UTF8.self).split(separator: " ").dropFirst().first ?? ""
                let path = String(target.prefix { $0 != "?" })
                requested.add(path)
                let body = answers[path] ?? ""
                let head = [
                    "HTTP/1.1 \(answers[path] == nil ? 404 : 200) OK",
                    "Content-Type: \(path.hasPrefix("/api/") ? "application/json" : "text/html")",
                    "Cache-Control: max-age=3600", "Content-Length: \(body.utf8.count)", "Connection: close",
                ]
                let answer = head.joined(separator: "\r\n") + "\r\n\r\n" + body
                connection.send(content: Data(answer.utf8), completion: .contentProcessed { _ in connection.cancel() })
            }
        }
        listener.start(queue: .global())
        while listener.port == nil || listener.port == .any { try await Task.sleep(for: .milliseconds(10)) }
        self.listener = listener
        self.requested = requested
        home = try #require(URL(string: "http://localhost:\(listener.port?.rawValue ?? 0)/"))
    }

    func stop() { listener.cancel() }
}

/// Answers from memory under a scheme of its own: nothing leaves the machine.
private final class FakeSite: URLSchemeHandler {
    let requested = Mutex<[String]>([])
    private let answers: [String: String]

    init(answers: [String: String]) { self.answers = answers }

    func reply(for request: URLRequest) -> AsyncThrowingStream<URLSchemeTaskResult, any Error> {
        AsyncThrowingStream { continuation in
            guard let url = request.url else { return continuation.finish(throwing: URLError(.badURL)) }
            let path = url.path(percentEncoded: false)
            requested.withLock { $0.append(path) }
            let type = path.hasPrefix("/api/") ? "application/json" : "text/html"
            let response = HTTPURLResponse(
                url: url,
                statusCode: answers[path] == nil ? 404 : 200,
                httpVersion: nil,
                headerFields: ["Content-Type": type]
            )
            guard let response else { return continuation.finish(throwing: URLError(.badServerResponse)) }
            continuation.yield(.response(response))
            continuation.yield(.data(Data((answers[path] ?? "").utf8)))
            continuation.finish()
        }
    }
}
