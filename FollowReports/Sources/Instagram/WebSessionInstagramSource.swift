import Foundation
import OSLog
import WebKit

/// Reads Instagram from inside a page on instagram.com, so the browser engine
/// attaches the session by itself. The app looks for the cookie to know whether
/// someone is signed in, and never keeps or sends its value.
///
/// The methods repeat `@MainActor` because Swift 6.4 otherwise takes some of
/// them as nonisolated, from the protocol, and refuses to compile.
@MainActor
final class WebSessionInstagramSource: InstagramSource {
    private let home: URL
    private let configuration: WebPage.Configuration
    /// Shared with the sign-in page; that is what makes the login visible here.
    private var dataStore: WKWebsiteDataStore { configuration.websiteDataStore }
    private var page: WebPage?

    /// The public identifier Instagram's own website sends when it is open on an iPhone.
    private static let webAppID = "1217981644879628"
    private static let pageSize = "50"
    private static let cacheTypes: Set = [WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache]
    /// Steps and statuses only: never who the account is.
    private static let log = Logger(subsystem: "com.colatte.followreports", category: "instagram")

    /// The token is the one the site keeps in the page for its own requests; it is not the session.
    static let script = """
        const headers = { "X-IG-App-ID": appID, "X-Requested-With": "XMLHttpRequest" };
        const token = document.cookie.match(/(?:^|; )csrftoken=([^;]+)/)?.[1];
        if (token) headers["X-CSRFToken"] = token;
        const response = await fetch(path, { headers, credentials: "include" });
        const landedOnLogin = response.redirected && new URL(response.url).pathname.startsWith("/accounts/login");
        return { status: response.status, body: await response.text(), landedOnLogin };
        """

    init(
        home: URL = InstagramHost.home,
        configuration: WebPage.Configuration = InstagramHost.pageConfiguration
    ) {
        self.home = home
        self.configuration = configuration
    }

    @MainActor func signedInAccountID() async -> String? {
        let cookies = await dataStore.httpCookieStore.allCookies().filter {
            $0.domain.hasSuffix("instagram.com") && !$0.value.isEmpty
        }
        // `ds_user_id` appears before two-factor is done; `sessionid` only after.
        guard cookies.contains(where: { $0.name == "sessionid" }) else { return nil }
        return cookies.first { $0.name == "ds_user_id" }?.value
    }

    @MainActor func account(id: String) async throws(InstagramError) -> Account {
        let page = try await loadedPage()
        let viewer = try await readAccount(id, on: page, needsCounts: false)
        Self.log.notice("home: status \(viewer.status), account found \(!viewer.body.isEmpty)")
        let username = try InstagramTranslation.account(from: viewer).username
        guard let url = InstagramHost.profile(of: username, on: home) else { throw .unexpectedResponse(status: 0) }
        try await open(url, on: page)
        let profile = try await readAccount(id, on: page, needsCounts: true)
        Self.log.notice("profile: status \(profile.status), counts found \(!profile.body.isEmpty)")
        return try InstagramTranslation.account(from: profile)
    }

    @MainActor func page(
        of list: ProfileList,
        accountID: String,
        after cursor: String?
    ) async throws(InstagramError) -> ProfilePage {
        var components = URLComponents()
        components.path = "/api/v1/friendships/\(accountID)/\(list.rawValue)/"
        components.queryItems = [URLQueryItem(name: "count", value: Self.pageSize)]
        if let cursor { components.queryItems?.append(URLQueryItem(name: "max_id", value: cursor)) }
        return try InstagramTranslation.page(from: await get(components.string ?? components.path))
    }

    /// The page is the real site, which would go on working in the background.
    /// What it cached may hold the lists, outside the encrypted file.
    @MainActor func endReading() async {
        page = nil
        await dataStore.removeData(ofTypes: Self.cacheTypes, modifiedSince: .distantPast)
    }

    @MainActor func signOut() async {
        page = nil
        await dataStore.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
    }

    private func get(_ path: String) async throws(InstagramError) -> InstagramResponse {
        let page = try await loadedPage()
        let result: Any?
        do {
            // An isolated world: scripts on the page cannot see or alter this call.
            result = try await page.callJavaScript(
                Self.script,
                arguments: ["path": path, "appID": Self.webAppID],
                contentWorld: .defaultClient
            )
        } catch {
            self.page = nil
            throw .unreachable
        }
        guard let answer = result as? [String: Any], let status = answer["status"] as? Int,
            let body = answer["body"] as? String
        else { throw .unexpectedResponse(status: 0) }
        Self.log.notice("list: status \(status), \(body.utf8.count) bytes")
        return InstagramResponse(status: status, body: body, landedOnLogin: answer["landedOnLogin"] as? Bool ?? false)
    }

    private func loadedPage() async throws(InstagramError) -> WebPage {
        if let page { return page }
        var configuration = configuration
        let scripts = WKUserContentController()
        scripts.addUserScript(
            WKUserScript(
                source: ProfilePageScript.observer,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true,
                in: .page
            )
        )
        configuration.userContentController = scripts
        let page = WebPage(configuration: configuration)
        // The home page names the signed-in account; a bare one such as robots.txt does not.
        try await open(home, on: page)
        self.page = page
        return page
    }

    private func open(_ url: URL, on page: WebPage) async throws(InstagramError) {
        do {
            for try await _ in page.load(url) {}
        } catch {
            self.page = nil
            throw .unreachable
        }
        if let refusal = InstagramTranslation.refusal(landingOn: page.url) {
            self.page = nil
            throw refusal
        }
    }

    private func readAccount(
        _ id: String,
        on page: WebPage,
        needsCounts: Bool
    ) async throws(InstagramError) -> InstagramResponse {
        let result: Any?
        do {
            // The page's own world, where the observer keeps what it saw.
            result = try await page.callJavaScript(
                ProfilePageScript.account,
                arguments: ["accountID": id, "needsCounts": needsCounts, "timeout": 20],
                contentWorld: .page
            )
        } catch {
            self.page = nil
            throw .unreachable
        }
        guard let answer = result as? [String: Any], let status = answer["status"] as? Int,
            let body = answer["body"] as? String
        else { throw .unexpectedResponse(status: 0) }
        return InstagramResponse(status: status, body: body)
    }
}
