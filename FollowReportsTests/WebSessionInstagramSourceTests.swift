import Foundation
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
