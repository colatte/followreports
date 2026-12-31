import Foundation
import WebKit

/// Where the sign-in page may navigate. Facebook is here because Instagram
/// offers it as a way to log in.
enum InstagramHost {
    // swift-format-ignore: NeverForceUnwrap
    static let home = URL(string: "https://www.instagram.com/")!  // A literal, always valid.
    private static let allowedDomains = ["instagram.com", "facebook.com"]

    /// The same for the sign-in and the readings, so Instagram sees one browser.
    @MainActor static var pageConfiguration: WebPage.Configuration {
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = .default()
        // `WebPage` leaves out the token `WKWebView` sends, and without it
        // Instagram serves its tablet page to an iPhone.
        configuration.applicationNameForUserAgent = "Mobile/15E148"
        return configuration
    }

    /// `nil` for a name Instagram would not accept, which could lead to another page.
    static func profile(of username: String, on home: URL) -> URL? {
        guard username.wholeMatch(of: /[A-Za-z0-9._]{1,30}/) != nil, username.contains(where: { $0 != "." }) else {
            return nil
        }
        return home.appending(path: username, directoryHint: .isDirectory)
    }

    static func allows(_ url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host()?.lowercased() else { return false }
        return allowedDomains.contains { host == $0 || host.hasSuffix(".\($0)") }
    }
}
