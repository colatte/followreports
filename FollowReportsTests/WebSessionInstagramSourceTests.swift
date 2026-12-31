import Foundation
import Network
import Synchronization
import Testing
import WebKit

@testable import FollowReports

@MainActor
@Suite struct WebSessionInstagramSourceTests {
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

    /// The real store keeps what the site lets it cache, and that may be the lists.
    @Test(.timeLimit(.minutes(3))) func endingAReadingLeavesNothingInTheDiskCache() async throws {
        let server = try await LocalServer(answers: [
            "/": "<html></html>",
            "/api/v1/friendships/7/followers/": #"{"users":[{"pk":"8","username":"bia"}]}"#,
        ])
        defer { server.stop() }
        let store = WKWebsiteDataStore(forIdentifier: UUID())
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = store
        let source = WebSessionInstagramSource(home: server.home, configuration: configuration)
        func cached() async -> Int { await store.dataRecords(ofTypes: [WKWebsiteDataTypeDiskCache]).count }

        // WebKit writes about a second after the answer. Asking again keeps one write
        // that never comes from hanging the test.
        for attempt in 0..<10 where await cached() == 0 {
            _ = try await source.page(of: .followers, accountID: "7", after: String(attempt))
            try await Task.sleep(for: .seconds(2))
        }
        try #require(await cached() > 0, "WebKit cached nothing, so the check below would prove nothing")
        await source.endReading()
        #expect(await cached() == 0)
    }
}

/// Answers on this machine over HTTP: WebKit caches nothing from a scheme of its own.
private final class LocalServer: Sendable {
    let home: URL
    private let listener: NWListener

    init(answers: [String: String]) async throws {
        let listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { connection in
            connection.start(queue: .global())
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { data, _, _, _ in
                let target =
                    String(decoding: data ?? Data(), as: UTF8.self).split(separator: " ").dropFirst().first ?? ""
                let path = String(target.prefix { $0 != "?" })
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
