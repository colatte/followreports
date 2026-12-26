import Foundation
import WebKit

/// Reads Instagram from inside a page on instagram.com, so the browser engine
/// attaches the session by itself and the app never copies the cookie out.
///
/// The methods repeat `@MainActor` because Swift 6.4 otherwise takes some of
/// them as nonisolated, from the protocol, and refuses to compile.
@MainActor
final class WebSessionInstagramSource: InstagramSource {
    /// Shared with the sign-in page; that is what makes the login visible here.
    private let dataStore = InstagramHost.pageConfiguration.websiteDataStore
    private var page: WebPage?

    /// The public identifier Instagram's own website sends when it is open on an iPhone.
    private static let webAppID = "1217981644879628"
    private static let pageSize = "50"

    @MainActor func signedInAccountID() async -> String? {
        let cookies = await dataStore.httpCookieStore.allCookies().filter {
            $0.domain.hasSuffix("instagram.com") && !$0.value.isEmpty
        }
        // `ds_user_id` appears before two-factor is done; `sessionid` only after.
        guard cookies.contains(where: { $0.name == "sessionid" }) else { return nil }
        return cookies.first { $0.name == "ds_user_id" }?.value
    }

    @MainActor func account(id: String) async throws(InstagramError) -> Account {
        try InstagramTranslation.account(from: await get("/api/v1/users/\(id)/info/"))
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

    @MainActor func signOut() async {
        page = nil
        await dataStore.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
    }

    private func get(_ path: String) async throws(InstagramError) -> InstagramResponse {
        let page = try await loadedPage()
        let script = """
            const response = await fetch(path, { headers: { "X-IG-App-ID": appID }, credentials: "include" });
            const landedOnLogin = response.redirected && new URL(response.url).pathname.startsWith("/accounts/login");
            return { status: response.status, body: await response.text(), landedOnLogin };
            """
        let result: Any?
        do {
            // An isolated world: scripts on the page cannot see or alter this call.
            result = try await page.callJavaScript(
                script,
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
        return InstagramResponse(status: status, body: body, landedOnLogin: answer["landedOnLogin"] as? Bool ?? false)
    }

    private func loadedPage() async throws(InstagramError) -> WebPage {
        if let page { return page }
        // Any page on the origin would do; this one is plain text and runs no scripts.
        guard let url = URL(string: "https://www.instagram.com/robots.txt") else { throw .unreachable }
        let page = WebPage(configuration: InstagramHost.pageConfiguration)
        do {
            for try await _ in page.load(url) {}
        } catch {
            throw .unreachable
        }
        self.page = page
        return page
    }
}
