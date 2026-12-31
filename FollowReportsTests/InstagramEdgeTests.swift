import Foundation
import Testing
import WebKit

@testable import FollowReports

@Suite struct InstagramEdgeTests {
    @Test(arguments: [
        ("https://www.instagram.com/accounts/login/", true),
        ("https://instagram.com/", true),
        ("https://m.facebook.com/login", true),
        ("http://www.instagram.com/", false),
        ("https://evilinstagram.com/", false),
        ("https://instagram.com.evil.example/", false),
        ("https://instagram.com@evil.example/", false),
        ("instagram://user", false),
    ])
    func signInStaysOnInstagram(address: String, allowed: Bool) throws {
        #expect(InstagramHost.allows(try #require(URL(string: address))) == allowed)
    }

    @Test func readsAPageWithNumericIdsAndCursor() throws {
        let body = """
            {"users":[{"pk":12,"username":"ana","full_name":"Ana","is_verified":true,
            "profile_pic_url":"https://example.com/a.jpg"},{"pk":"34","username":"bia"}],"next_max_id":50}
            """
        let page = try InstagramTranslation.page(from: InstagramResponse(status: 200, body: body))
        #expect(page.profiles.map(\.id) == ["12", "34"])
        #expect(page.profiles.first?.isVerified == true)
        #expect(page.nextCursor == "50")
    }

    @Test func readsAnAccountWithOnlyWhatIsRequired() throws {
        let body = #"{"user":{"pk":"7","username":"ana","follower_count":12,"following_count":3}}"#
        let account = try InstagramTranslation.account(from: InstagramResponse(status: 200, body: body))
        #expect(account.id == "7")
        #expect(account.followerCount == 12)
        #expect(account.followingCount == 3)
        #expect(account.fullName.isEmpty)
    }

    @Test func accountWithoutCountsIsRefused() {
        let body = #"{"user":{"pk":7,"username":"ana"}}"#
        #expect(throws: InstagramError.unexpectedResponse(status: 200)) {
            try InstagramTranslation.account(from: InstagramResponse(status: 200, body: body))
        }
    }

    @Test func landingOnTheLoginPageMeansSignedOut() {
        let response = InstagramResponse(status: 200, body: "<html></html>", landedOnLogin: true)
        #expect(throws: InstagramError.signedOut) { try InstagramTranslation.account(from: response) }
    }

    @Test(arguments: [
        ("https://www.instagram.com/", nil),
        ("https://www.instagram.com/accounts/login/?next=%2F", InstagramError.signedOut),
        ("https://www.instagram.com/challenge/action/", .verificationRequired),
        ("https://www.instagram.com/auth_platform/codeentry/", .verificationRequired),
    ])
    func landingElsewhereSaysWhatIsPending(address: String, expected: InstagramError?) {
        #expect(InstagramTranslation.refusal(landingOn: URL(string: address)) == expected)
    }

    /// `fetch` is replaced before the script runs: nothing leaves the machine.
    @MainActor @Test func requestCarriesTheTokenThePageHolds() async throws {
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = .nonPersistent()
        let page = WebPage(configuration: configuration)
        let base = try #require(URL(string: "https://example.com/"))
        for try await _ in page.load(html: "<html></html>", baseURL: base) {
        }
        _ = try await page.callJavaScript(
            """
            Object.defineProperty(document, "cookie", { get: () => "mid=1; csrftoken=abc; wd=2" });
            globalThis.fetch = async (path, options) => ({
                status: 200, redirected: false, text: async () => JSON.stringify([path, options.headers]),
            });
            """,
            contentWorld: .defaultClient
        )
        let answer = try await page.callJavaScript(
            WebSessionInstagramSource.script,
            arguments: ["path": "/list", "appID": "7"],
            contentWorld: .defaultClient
        )
        let body = try #require((answer as? [String: Any])?["body"] as? String)
        #expect(body == #"["/list",{"X-IG-App-ID":"7","X-Requested-With":"XMLHttpRequest","X-CSRFToken":"abc"}]"#)
    }

    @Test(arguments: [("ana.b_1", true), ("..", false), ("ana/../x", false), ("", false), ("ana?x", false)])
    func profileAddressOnlyTakesAUsername(username: String, accepted: Bool) {
        let expected = accepted ? "https://www.instagram.com/\(username)/" : nil
        #expect(InstagramHost.profile(of: username, on: InstagramHost.home)?.absoluteString == expected)
    }

    /// Loads made-up HTML with the observer in place, as the reading does.
    @MainActor private func readAccount(html: String, needsCounts: Bool) async throws -> InstagramResponse {
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = .nonPersistent()
        let scripts = WKUserContentController()
        // Stands in for the network before the observer wraps it: nothing leaves the machine.
        let network = """
            window.fetch = async (path) => new Response(window.answers[path].body, { status: window.answers[path].status });
            """
        for source in [network, ProfilePageScript.observer] {
            scripts.addUserScript(
                WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page)
            )
        }
        configuration.userContentController = scripts
        let page = WebPage(configuration: configuration)
        for try await _ in page.load(html: html, baseURL: try #require(URL(string: "https://example.com/"))) {
        }
        let answer = try await page.callJavaScript(
            ProfilePageScript.account,
            arguments: ["accountID": "7", "needsCounts": needsCounts, "timeout": 2],
            contentWorld: .page
        )
        let values = try #require(answer as? [String: Any])
        return InstagramResponse(
            status: try #require(values["status"] as? Int),
            body: try #require(values["body"] as? String)
        )
    }

    @MainActor @Test func findsTheAccountInWhatThePageEmbeds() async throws {
        let html = """
            <script type="application/json">{"a":[{"id":"9","username":"other"},{"id":"7","username":"ana"}]}</script>
            """
        let account = try InstagramTranslation.account(from: await readAccount(html: html, needsCounts: false))
        #expect(account.username == "ana")
    }

    @MainActor @Test func readsTheCountsThePageAsksFor() async throws {
        let html = """
            <script type="application/json">{"viewer":{"id":"7","username":"ana"}}</script>
            <script>
            window.answers = { "/api/graphql": { status: 200, body: JSON.stringify({ data: { users: [
                { pk: "9", username: "other", follower_count: 1, following_count: 1 },
                { pk: "7", username: "ana", full_name: "Ana", follower_count: 12, following_count: 3 },
            ] } }) } };
            fetch("/api/graphql");
            </script>
            """
        let account = try InstagramTranslation.account(from: await readAccount(html: html, needsCounts: true))
        #expect(account.id == "7")
        #expect(account.fullName == "Ana")
        #expect(account.followerCount == 12)
        #expect(account.followingCount == 3)
    }

    /// Without the counts a list cut short would pass for whole.
    @MainActor @Test func profileWithoutCountsIsRefused() async throws {
        let html = #"<script type="application/json">{"viewer":{"id":"7","username":"ana"}}</script>"#
        let response = try await readAccount(html: html, needsCounts: true)
        #expect(throws: InstagramError.unexpectedResponse(status: 200)) {
            try InstagramTranslation.account(from: response)
        }
    }

    @MainActor @Test func limitedProfileIsToldApart() async throws {
        let html = """
            <script>window.answers = { "/api/graphql": { status: 429, body: "" } }; fetch("/api/graphql");</script>
            """
        let response = try await readAccount(html: html, needsCounts: true)
        #expect(throws: InstagramError.rateLimited) { try InstagramTranslation.account(from: response) }
    }

    /// The site makes many requests of its own; one refused does not mean the account is limited.
    @MainActor @Test func anotherRefusedRequestIsNotALimit() async throws {
        let html = """
            <script>
            window.answers = {
                "/graphql/a": { status: 200, body: "{}" }, "/graphql/b": { status: 429, body: "" },
            };
            fetch("/graphql/a"); fetch("/graphql/b");
            </script>
            """
        let response = try await readAccount(html: html, needsCounts: true)
        #expect(throws: InstagramError.unexpectedResponse(status: 200)) {
            try InstagramTranslation.account(from: response)
        }
    }

    @MainActor @Test func readsAnAnswerWithAPrefixAndSeveralLines() async throws {
        let html = #"""
            <script>
            const user = { pk: "7", username: "ana", follower_count: 12, following_count: 3 };
            window.answers = { "/api/graphql": { status: 200, body: `for (;;);${JSON.stringify({ user })}\n{"x":1}` } };
            fetch("/api/graphql");
            </script>
            """#
        let account = try InstagramTranslation.account(from: await readAccount(html: html, needsCounts: true))
        #expect(account.followerCount == 12)
    }

    @Test func lastPageHasNoCursor() throws {
        let page = try InstagramTranslation.page(from: InstagramResponse(status: 200, body: #"{"users":[]}"#))
        #expect(page.nextCursor == nil)
    }

    @Test(arguments: [
        (429, "", InstagramError.rateLimited),
        (401, #"{"message":"Please wait a few minutes before you try again.","require_login":true}"#, .rateLimited),
        (401, #"{"message":"login_required"}"#, .signedOut),
        (400, #"{"message":"checkpoint_required"}"#, .verificationRequired),
        (200, "<html></html>", .unexpectedResponse(status: 200)),
        (500, "", .unexpectedResponse(status: 500)),
    ])
    func namesEachRefusal(status: Int, body: String, expected: InstagramError) {
        #expect(throws: expected) {
            try InstagramTranslation.page(from: InstagramResponse(status: status, body: body))
        }
    }
}
