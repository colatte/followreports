import Foundation
import WebKit

/// Where the sign-in page may navigate. Facebook is here because Instagram
/// offers it as a way to log in.
enum InstagramHost {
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

    static func allows(_ url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host()?.lowercased() else { return false }
        return allowedDomains.contains { host == $0 || host.hasSuffix(".\($0)") }
    }
}
